# Acme Engagements - Salesforce Technical Assessment

## Overview

This project implements a consulting Engagement management system for Acme Services. It allows sales representatives to track Engagements related to Accounts, Contacts, and Opportunities, along with associated activities (calls, emails, meetings).

## What Was Built

### 1. Data Model (`Engagement__c`)
Custom object with the following fields:
- **Name** (Text) - Engagement name
- **Account__c** (Lookup → Account) - Related account
- **Primary_Contact__c** (Lookup → Contact) - Primary contact
- **Related_Opportunity__c** (Lookup → Opportunity) - Related opportunity
- **Status__c** (Picklist: Planned, In Progress, On Hold, Completed)
- **Start_Date__c** (Date)
- **End_Date__c** (Date)
- **Budget__c** (Currency)

**Settings enabled:** Allow Activities, Notes & Attachments, Reporting, Search

### 2. Activities Integration
Activities (Tasks, Events, Emails) are enabled on the Engagement object and displayed in the Activity Timeline on the record page.

### 3. Lightning Record Page
Custom record page for Engagement featuring:
- Highlights Panel
- **engagementSummary** LWC component
- Record Details
- Activity Timeline (Open Activities + Activity History)
- Files/Attachments related list

### 4. List Views
| Name | Description |
|------|-------------|
| **My Open Engagements** | Status ≠ Completed, filtered by Owner = Current User |
| **Engagements by Account** | All Engagements with Account grouping (add chart via UI) |

### 5. LWC: `engagementSummary`
**Location:** `force-app/main/default/lwc/engagementSummary/`

Displays:
- Related Opportunity Amount (if any)
- Count of Completed Tasks
- Count of Upcoming Events
- **"Quick Follow-Up Call"** button → Creates a Task with:
  - Type: Call
  - Due Date: Tomorrow
  - Subject: "Follow-up on {Engagement Name}"

### 6. Apex Controller: `EngagementController`
**Location:** `force-app/main/default/classes/EngagementController.cls`

Methods:
- `getActivitySummary(Id recordId)` - Returns activity counts and opportunity amount
- `createFollowUpTask(Id recordId, String engagementName)` - Creates follow-up Task

### 7. Flow Automation
**Name:** `Opportunity_Stage_Change_Flow`

**Trigger:** When Opportunity Stage changes to "Negotiation/Review" AND Related Engagement is populated

**Action:** Creates a Task on the Engagement:
- Subject: "Prepare proposal"
- Due Date: Today + 2 business days
- Priority: High
- Owner: Opportunity Owner

**Fault Handling:** Logs errors to debug log

### 8. Custom Report Type
**Name:** `Engagements with Opportunities`
- Primary Object: Engagement__c
- Related Object: Opportunity (via Related_Opportunity__c)

---

## How to Test Each Component

### Testing Activities (#3)
1. Create a new Engagement record
2. From the record page:
   - Click **Log a Call** → Fill details → Save
   - Click **New Event** → Schedule a meeting → Save
   - Click **Email** → Compose and send
3. Verify activities appear in the Activity Timeline

### Testing Record Page + LWC (#4, #6)
1. Navigate to any Engagement record
2. Verify:
   - Highlights Panel shows key fields
   - `engagementSummary` component displays:
     - Opportunity Amount (or N/A if none)
     - Completed Tasks count
     - Upcoming Events count
3. Click **"Quick Follow-Up Call"** button
4. Verify a new Task is created with due date = tomorrow

### Testing List Views (#5)
1. Navigate to Engagements tab
2. Select **"My Open Engagements"** view
   - Should show only non-Completed engagements owned by you
3. Select **"Engagements by Account"** view
4. Click the chart icon → Add a Donut chart (Sum of Budget by Account)

### Testing Flow Automation (#7)
1. Create an Engagement record
2. Create/Edit an Opportunity:
   - Set **Related Engagement** to the Engagement
   - Change Stage to **"Negotiation/Review"**
3. Save the Opportunity
4. Navigate to the Engagement → Check Activity Timeline
5. Verify "Prepare proposal" Task was created with High priority

### Testing Reports (#8)
1. Go to **Reports** tab
2. Create new report using **"Engagements with Opportunities"** report type
3. Add columns: Engagement Name, Account, Status, Opportunity, Amount, Start Date, End Date
4. Add a Bar chart (Sum of Amount grouped by Status)
5. Save as **"Engagement Pipeline"**

---

## File Structure

```
force-app/main/default/
├── classes/
│   ├── EngagementController.cls
│   ├── EngagementController.cls-meta.xml
│   ├── EngagementControllerTest.cls
│   └── EngagementControllerTest.cls-meta.xml
├── flows/
│   └── Opportunity_Stage_Change_Flow.flow-meta.xml
├── flexipages/
│   └── Engagement_Record_Page.flexipage-meta.xml
├── lwc/
│   └── engagementSummary/
│       ├── engagementSummary.html
│       ├── engagementSummary.js
│       ├── engagementSummary.css
│       └── engagementSummary.js-meta.xml
├── objects/
│   ├── Engagement__c/
│   │   ├── Engagement__c.object-meta.xml
│   │   ├── fields/
│   │   │   ├── Account__c.field-meta.xml
│   │   │   ├── Primary_Contact__c.field-meta.xml
│   │   │   ├── Related_Opportunity__c.field-meta.xml
│   │   │   ├── Status__c.field-meta.xml
│   │   │   ├── Start_Date__c.field-meta.xml
│   │   │   ├── End_Date__c.field-meta.xml
│   │   │   └── Budget__c.field-meta.xml
│   │   └── listViews/
│   │       ├── My_Open_Engagements.listView-meta.xml
│   │       └── Engagements_by_Account.listView-meta.xml
│   └── Opportunity/
│       └── fields/
│           └── Related_Engagement__c.field-meta.xml
├── reportTypes/
│   └── Engagements_with_Opportunities.reportType-meta.xml
└── tabs/
    └── Engagement__c.tab-meta.xml
```

---

## Deployment Instructions

### Prerequisites
- Salesforce CLI installed
- Developer Edition org created

### Steps

1. **Authenticate with your org:**
   ```bash
   sf org login web -a AcmeDevOrg
   ```

2. **Deploy all metadata:**
   ```bash
   sf project deploy start -o AcmeDevOrg
   ```

3. **Run tests:**
   ```bash
   sf apex run test -n EngagementControllerTest -o AcmeDevOrg --result-format human
   ```

4. **Post-deployment (Manual Steps):**
   - Add Engagement tab to Sales app (App Manager → Sales → Navigation Items)
   - Activate the Engagement Record Page (Lightning App Builder → Activate)
   - Add list view chart to "Engagements by Account" view
   - Create the "Engagement Pipeline" report

---

## Assumptions

1. Using standard Stage value "Negotiation/Review" for the Flow trigger
2. Currency is set to USD (can be modified in component)
3. Activity Timeline component is available in the org
4. Standard Sales app exists for adding the Engagement tab

---

## Author
Acme Services Developer - Technical Assessment 2024
