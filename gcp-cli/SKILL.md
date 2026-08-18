# Google Cloud CLI (gcloud) Skill

## Overview

Use this skill to interact with Google Cloud Platform (GCP) via the official `gcloud` CLI: authentication, project management, resource auditing, and cleanup. Confirmed working against `andres.ramirez@equilibrio.agency` (GCP SDK 579.0.0).

## Prerequisites

- `gcloud` CLI installed and up to date: `gcloud components update`
- Active account configured (check with `gcloud auth list`)

## Core Workflows

### 1. Authentication

- **Login (interactive, browser):** `gcloud auth login`
- **Set up Application Default Credentials (ADC):** `gcloud auth application-default login`
- **List active accounts:** `gcloud auth list`
- **Verify active config:** `gcloud config list`
- **Print ADC access token:** `gcloud auth application-default print-access-token`
- **Select account:** `gcloud config set account <EMAIL>`

**Note:** If `gcloud projects list` fails with "Reauthentication failed. cannot prompt during non-interactive execution", re-run `gcloud auth login` (interactive) to refresh tokens.

### 2. Project Management

- **List all projects (ID, name, number):**
  ```bash
  gcloud projects list
  ```
- **Describe a project (org, state, create time):**
  ```bash
  gcloud projects describe <PROJECT_ID>
  ```
- **Get project ancestors / org hierarchy:**
  ```bash
  gcloud projects get-ancestors <PROJECT_ID>
  gcloud projects get-ancestors-iam-policy <PROJECT_ID>
  ```
- **Get project IAM policy:**
  ```bash
  gcloud projects get-iam-policy <PROJECT_ID> --format=json
  ```
- **Create a project:**
  ```bash
  gcloud projects create <PROJECT_ID> --name="<NAME>"
  ```
- **Set active project:**
  ```bash
  gcloud config set project <PROJECT_ID>
  ```

### 3. Resource Auditing (which projects are actually used)

For each project, inspect deployed resources to determine if it is active:

- **Compute Engine instances:**
  ```bash
  gcloud compute instances list --project=<PROJECT_ID>
  ```
- **Cloud Run services:**
  ```bash
  gcloud run services list --project=<PROJECT_ID>
  ```
- **Cloud SQL instances:**
  ```bash
  gcloud sql instances list --project=<PROJECT_ID>
  ```
- **Storage buckets:**
  ```bash
  gcloud storage buckets list --project=<PROJECT_ID>
  ```
- **Enabled APIs (count / inspect):**
  ```bash
  gcloud services list --enabled --project=<PROJECT_ID>
  gcloud services list --enabled --project=<PROJECT_ID> --format="value(config.name)" | wc -l
  ```
- **GKE clusters:**
  ```bash
  gcloud container clusters list --project=<PROJECT_ID>
  ```
- **BigQuery datasets:**
  ```bash
  bq ls --project_id=<PROJECT_ID>
  ```
- **All resources via Cloud Asset Inventory (if enabled):**
  ```bash
  gcloud asset search-all-resources --scope=projects/<PROJECT_ID>
  ```

**Recommended audit pattern** to flag empty/unused projects:
1. `gcloud projects list` to enumerate all projects.
2. For each project, count enabled services (`gcloud services list --enabled ... | wc -l`).
3. Inspect high-signal resources: Firebase (`firebase.googleapis.com`), App Engine (`appengine.googleapis.com/Application`), Firestore (`firestore.googleapis.com/Database`), BigQuery datasets, and storage buckets.
4. Projects with 0 enabled services and no resources are safe candidates for cleanup.

**Note:** "My First Project" or `sys-*` names are usually auto-created trial/sandbox projects. Empty projects often still have ~22 default APIs enabled (BigQuery/Storage/Datastore) but no actual datasets, tables, buckets, or apps — treat those as unused unless resources exist.

### 4. Cleanup & Deletion

- **Delete a project (schedules deletion after 30 days):**
  ```bash
  gcloud projects delete <PROJECT_ID> --quiet
  ```
- **Restore a deleted project (within 30-day window):**
  ```bash
  gcloud projects undelete <PROJECT_ID>
  ```
- **Check lifecycle state (ACTIVE / DELETE_REQUESTED):**
  ```bash
  gcloud projects describe <PROJECT_ID>
  ```

### 5. Permissions & IAM

- Projects under an **organization** (`gcloud projects describe` shows `parent.type: organization`) inherit IAM from org level; project-level policies may be empty.
- **Deletion requires** `resourcemanager.projects.delete` permission (role `roles/resourcemanager.projectDeleter` / `roles/owner`).
- If `gcloud projects delete` fails with "The caller does not have permission", the current account lacks the delete permission — an org admin must grant it via **Console > IAM & Admin > IAM** (Grant access to the account, role `Project Deleter` or `Owner`), or delete from the web console.
- To check enabled services for Firebase/Analytics/reCAPTCHA hints:
  ```bash
  gcloud services list --enabled --project=<PROJECT_ID> | grep -iE "firebase|analytics|recaptcha"
  ```

## Troubleshooting & Notes

- **"Reauthentication failed":** run `gcloud auth login` interactively (re-auth prompt is non-interactive in scripts).
- **"Default credentials were not found":** run `gcloud auth application-default login`.
- **`gcloud bq datasets` invalid command:** use `bq ls --project_id=<PROJECT_ID>` instead.
- **Empty IAM policy bindings** on an org-owned project is normal; permissions come from ancestors.
- Deletion is always preferred to be reviewed with the user before executing; never delete projects without explicit user confirmation.
