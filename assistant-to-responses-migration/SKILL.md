---
name: assistant-to-responses-migration
description: Migrates Next.js chatbot projects from OpenAI Assistants API to Responses API + AI SDK 5. Use when the user needs to migrate a chatbot, update openai/ai packages, replace useAssistant with useChat, or fix broken Assistants API implementations after the August 2026 shutdown.
---

# Assistants API → Responses API Migration

## Context

OpenAI shut down the Assistants API on August 26, 2026. The replacement is the **Responses API** combined with **AI SDK 5** (`streamText` + `useChat`). This skill guides you through migrating any Next.js chatbot project.

## Quick Detection

Use this skill when you see:
- `AssistantResponse` from `ai` package
- `useAssistant` from `ai/react`
- `openai.beta.threads.*` calls
- `OPENAI_ASSISTANT_ID` env var
- Errors like "AssistantResponse is not a function" or 404 on Assistants endpoints

---

## Step-by-Step Migration

### 1. Update Dependencies

```bash
npm i openai@^7.6.0 ai@^5.0.245 @ai-sdk/openai@^2.0.119 @ai-sdk/react@^2.0.248
```

| Package | Before | After | Reason |
|---|---|---|---|
| `openai` | `^4.x` | `^7.x` | v4 has no `responses` method |
| `ai` | `^3.x` | `^5.x` | v3 had `AssistantResponse` (deprecated) |
| `@ai-sdk/openai` | `^0.x` or missing | `^2.x` | Now used for `openai.responses()` |
| `@ai-sdk/react` | — | `^2.x` | Hooks moved from `ai/react` to `@ai-sdk/react` |

### 2. Update Environment Variables

**Remove:**
```
OPENAI_ASSISTANT_ID=asst_xxxxx
```

**Add:**
```
OPENAI_API_KEY=sk-proj-xxxxx
OPENAI_MODEL=gpt-4o-mini
OPENAI_VECTOR_STORE_IDS=vs_xxxxx
OPENAI_INSTRUCTIONS=Your system prompt here
OPENAI_TEMPERATURE=0.2
```

**Update `src/env.js`** (if using t3-oss/env):
```javascript
server: {
  OPENAI_API_KEY: z.string().min(1),
  OPENAI_MODEL: z.string().default('gpt-4o-mini'),
  OPENAI_VECTOR_STORE_IDS: z.string().min(1),
  OPENAI_INSTRUCTIONS: z.string().default('Your default prompt'),
  OPENAI_TEMPERATURE: z.string().default('0.2').transform(Number),
  // ... keep other vars
}
```

### 3. Rewrite API Route

**File:** `src/app/api/assistant/route.ts`

**Before (Assistants API):**
```typescript
import { AssistantResponse } from 'ai'
import OpenAI from 'openai'

const openai = new OpenAI({ apiKey: env.OPENAI_API_KEY })

export async function POST(req: Request) {
  const { message, threadId, data } = await req.json()

  // Create thread
  const thread = threadId
    ? { id: threadId }
    : await openai.beta.threads.create({})

  // Add message
  await openai.beta.threads.messages.create(thread.id, {
    role: 'user',
    content: message
  })

  // Stream response
  return AssistantResponse(
    { threadId: thread.id, messageId: data?.messageId },
    async ({ forwardStream }) => {
      const stream = openai.beta.threads.runs.stream(thread.id, {
        assistant_id: env.OPENAI_ASSISTANT_ID
      })
      await forwardStream(stream)
    }
  )
}
```

**After (Responses API):**
```typescript
import { openai } from '@ai-sdk/openai'
import { convertToModelMessages, streamText, type UIMessage } from 'ai'
import { env } from '@/env'

export const runtime = 'nodejs'
export const dynamic = 'force-dynamic'

export async function POST(req: Request) {
  const { messages, recaptchaToken } = await req.json()

  // ... rate limit + captcha validation ...

  const vectorStoreIds = env.OPENAI_VECTOR_STORE_IDS
    .split(',')
    .map(s => s.trim())
    .filter(Boolean)

  const result = streamText({
    model: openai.responses(env.OPENAI_MODEL),
    messages: convertToModelMessages(messages),
    tools: {
      file_search: openai.tools.fileSearch({ vectorStoreIds })
    },
    temperature: env.OPENAI_TEMPERATURE,
    system: env.OPENAI_INSTRUCTIONS
  })

  return result.toUIMessageStreamResponse()
}
```

### 4. Rewrite Client Component

**File:** `src/client/components/Chat.tsx`

**Before:**
```typescript
import { useAssistant } from 'ai/react'

const { messages, input, handleInputChange, status, submitMessage, setInput, stop } = useAssistant({
  api: '/api/assistant',
  onError: err => console.error(err)
})

// Submit
void submitMessage(event, { data: { recaptchaToken } })

// Render
const text = m.content ?? ''
```

**After:**
```typescript
import { useChat } from '@ai-sdk/react'
import { DefaultChatTransport, type UIMessage } from 'ai'
import { useState, useRef } from 'react'

const [input, setInput] = useState('')
const recaptchaTokenRef = useRef<string | null>(null)

const { messages, sendMessage, status, stop } = useChat({
  transport: new DefaultChatTransport({
    api: '/api/assistant',
    prepareSendMessagesRequest: ({ id, messages }) => ({
      body: {
        id,
        messages,
        recaptchaToken: recaptchaTokenRef.current
      }
    })
  }),
  onError: err => console.error(err)
})

// Submit
sendMessage({ text: input }, { body: { recaptchaToken: recaptchaTokenRef.current } })
setInput('')

// Render (message format changed)
const text = m.parts
  ?.filter((p): p is { type: 'text'; text: string } => p.type === 'text')
  .map(p => p.text)
  .join('') ?? ''
```

### 5. Key Differences Summary

| Aspect | Before (Assistants) | After (Responses) |
|---|---|---|
| **State** | `threadId` round-trip | `messages` array sent each time |
| **Model** | `assistant_id` (dashboard) | `openai.responses(model)` (code) |
| **Instructions** | Dashboard only | `system` param (env var) |
| **file_search** | Implicit in Assistant | Explicit: `openai.tools.fileSearch()` |
| **Streaming** | `AssistantResponse` + `forwardStream` | `streamText` + `toUIMessageStreamResponse()` |
| **Tool calls** | Manual `requires_action` loop | Auto-handled by `streamText` |
| **Client hook** | `useAssistant` from `ai/react` | `useChat` from `@ai-sdk/react` |
| **Message format** | `m.content` (string) | `m.parts` (array) |
| **Extra data** | `data: { recaptchaToken }` | `body: { recaptchaToken }` in transport |

### 6. Testing Checklist

- [ ] `npm run build` passes
- [ ] Local dev: send message, verify response
- [ ] file_search returns results from vector store
- [ ] reCAPTCHA flow works (token → server → validation)
- [ ] Rate limiting works (30 req / 10 min)
- [ ] Error messages display correctly
- [ ] Deploy to Vercel Preview → smoke test
- [ ] Deploy to Production → monitor logs

### 7. Common Pitfalls

| Issue | Solution |
|---|---|
| `OPENAI_INSTRUCTION` vs `OPENAI_INSTRUCTIONS` | Env var name must match exactly (with S) |
| Vector store returns empty | Check file status is "completed" in OpenAI dashboard |
| 401 Unauthorized | Key must be from same project as vector store |
| `m.content` is undefined | Use `m.parts` array (AI SDK 5 change) |
| reCAPTCHA token not reaching server | Use `prepareSendMessagesRequest` in transport |
| Build fails with type errors | Ensure `@ai-sdk/react@^2.x` not `ai/react` |

---

## Reference Implementation

The canonical implementation is in:
- `chatbot-equilibrio-ai/src/app/api/assistant/route.ts` (server)
- `chatbot-equilibrio-ai/src/client/components/Chat.tsx` (client)
- `chatbot-equilibrio-ai/src/env.js` (env vars)

Full migration docs: `chatbot-equilibrio-ai/MIGRACION-ASSISTANTS-TO-RESPONSES.md`

## Official References

- [OpenAI Migration Guide](https://platform.openai.com/docs/assistants/migration)
- [Responses API Docs](https://platform.openai.com/docs/guides/migrate-to-responses)
- [AI SDK 5 Migration](https://ai-sdk.dev/docs/migration-guides/migration-guide-5-0)
- [file_search Tool](https://platform.openai.com/docs/guides/tools-file-search)
