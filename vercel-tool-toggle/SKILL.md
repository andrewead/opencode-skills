---
name: vercel-tool-toggle
description: "Habilita o deshabilita herramientas del MCP de Vercel en opencode para resolver errores de compatibilidad con Gemini (boolean enums en schemas). USE FOR: habilitar tool vercel, deshabilitar tool vercel, error gemini tools, invalid value function_declarations, toggle vercel mcp tool, fix gemini enum, habilitar deshabilitar herramienta vercel. DO NOT USE FOR: agregar proveedores opencode, configurar MCP, instalar MCP."
---

# vercel-tool-toggle

## Contexto

La API de Gemini rechaza schemas de tools que usan `const: true/false` en uniones `oneOf`, convirtiéndolos a `enum: [true]` / `enum: [false]` (TYPE_STRING no acepta booleans). Esto afecta a tools del MCP de Vercel, específicamente a `vercel_update_project_deployment_protection` que usa `const` en sus parámetros `passwordProtection`, `ssoProtection` y `trustedIps`.

Error típico:
```
Invalid value at 'tools[0].function_declarations[44].parameters.properties[2].value.one_of[0].properties[0].value.enum[0]' (TYPE_STRING), true
```

## Config Location

`~/.config/opencode/opencode.jsonc`

## Deshabilitar una tool

Agregar o modificar la sección `tools` (antes de `"mcp"`):

```jsonc
"tools": {
  "vercel_update_project_deployment_protection": false
},
```

Si ya existe una sección `tools`, agregar la key sin duplicar la sección.

## Habilitar una tool

Cambiar `false` a `true`, o eliminar la key (si es la única, eliminar toda la sección `tools`).

## Método

1. **Siempre** usar Read para leer el archivo actual
2. Editar con Edit (nunca sed, awk, echo)
3. Verificar el JSON con `node -e "JSON.parse(require('fs').readFileSync(...))"`
4. Recordar al usuario reiniciar opencode para que los cambios surtan efecto

## Diagnóstico

Si tras deshabilitar `vercel_update_project_deployment_protection` aparece otro error `function_declarations[N]` con distinto índice:

1. Identificar la tool por el índice del error (`N`)
2. Buscar en las tools disponibles cuál tiene `oneOf` con `const: true/false` o `enum` booleanos
3. Deshabilitarla con el mismo procedimiento: `"nombre_de_la_tool": false`

Tools conocidas con este problema en el Vercel MCP:
- `vercel_update_project_deployment_protection` (passwordProtection, ssoProtection, trustedIps)
