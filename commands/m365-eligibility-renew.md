---
description: Renew all expired and expiring M365 eligibilities for the current user via M365 Pulse Identity Hub
allowed-tools: mcp__playwright__browser_navigate, mcp__playwright__browser_snapshot, mcp__playwright__browser_take_screenshot, mcp__playwright__browser_click
---

Renew all expired and expiring M365 eligibilities for the current user.

## Arguments

Parse `$ARGUMENTS` for the following flags:

- `--list` — only display the expired and expiring eligibilities without renewing anything. No flyouts, no clicks. Just report the list grouped by status and stop.
- `--first` — only process the **first** expired or expiring eligibility in the list, then stop.
- `--name <value>` — only process the eligibility whose name **exactly matches** `<value>`. If found but not expired/expiring, report it as skipped with its current status. If not found at all, report it as not found.

`--list` takes priority over all other flags. `--name` takes priority over `--first`.

## Steps

### 1. Open the Eligibilities Page

Use the Playwright MCP tool to navigate to:
https://m365pulse.microsoft.com/idm/identity/access/Eligibilities/MyEligibility

Take a screenshot after navigation.

### 2. Handle Login if Needed

If the page shows a Microsoft login screen (i.e. the URL contains `login.microsoftonline.com` or `login.live.com`), inform the user:

"The browser needs you to log in. Please complete the login in the Playwright browser window, then let me know when you're done."

Wait for the user to confirm they've logged in, then take a screenshot to confirm the eligibilities page is loaded before continuing.

### 3. Find All Eligible Items to Renew

Take a screenshot and snapshot of the page. Scroll down if needed to capture all items.

- If `--list` was provided: identify all rows where Status is **Expired** or **Expiring (Inactivity)**, then skip directly to step 5 (List Report) without opening any flyouts or clicking Renew.
- If `--name` was provided: locate the single row whose name matches exactly. If not found, stop and report it as not found.
- Otherwise: identify all rows where the Status is **Expired** (red) or **Expiring (Inactivity)** (yellow/orange) and collect the full list before starting renewals.

### 4. Renew Each Eligibility

For each eligibility to process (just the named one if `--name` was passed; stop after the first if `--first` was passed; otherwise all expired/expiring ones in order):

1. Click on the **eligibility name** in the grid to open the flyout panel on the right.
2. Take a screenshot to confirm the flyout opened.
3. Check if a **Renew** button is present at the bottom of the flyout.
   - **If Renew button exists**: Click it. Check whether the UI shows a success message (e.g. "Request submitted successfully for approval.") or an error. Take a screenshot. Record the outcome as **submission succeeded** or **submission failed** based on what the UI shows — do not wait for the actual approval to complete.
   - **If no Renew button** (or button is disabled/grayed out): Record the eligibility name, status, and any visible reason as could not start renewal. Close the flyout and move on.
4. Close the flyout (or it may close automatically) before moving to the next item.

### 5. Report Results

**If `--list` was passed**, report only the list — no renewal actions were taken:

```
## M365 Eligibility Status

### Expired
- EligibilityName — Expired On: <date>

### Expiring (Inactivity)
- EligibilityName — Expires On: <date>
```

Remind the user they can run `/m365-eligibility-renew --name <name>` to renew a specific one.

---

**Otherwise**, provide a renewal summary. Clarify that results reflect whether the **renewal request was successfully submitted**, not whether it was approved.

**Renewal Request Submitted** - list each eligibility name and its previous status.

**Could Not Submit Renewal** - list each eligibility name with the reason visible in the UI, or "No Renew button available" if none was shown.

If all submissions succeeded, say so clearly. If any failed, explain what was visible in the UI for each failure.
