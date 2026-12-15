# Mobile API Reference

Source: supplied `mobile.md`, last updated **17 November 2026**.

This reference lists request methods, URLs, parameters, payloads, response examples,
and errors for the mobile app. All examples are synthetic. Deployment and test
results mentioned in the source are backend-reported, not verified in this app.

The supplied guide is not a complete specification for every listed endpoint.
**Not specified** below means the source did not provide that contract; it does not
mean an endpoint accepts an empty payload or returns an empty response. Detailed
module documents mentioned below were not supplied with this file.

## Request and response index

Use the server origin as `BASE_URL`; paths below already include `/api/`.
In this Flutter project, `Env.baseUrl` already ends in `/api/`, so Dio request
paths must omit that prefix to avoid duplicating it.

All endpoints require `Accept: application/json`. JSON bodies use
`Content-Type: application/json`. All endpoints except login and token refresh
require `Authorization: Bearer <access_token>`.

| Method | API path | Request parameters / body | Response contract supplied |
|---|---|---|---|
| POST | `/api/auth/login/` | JSON: `username`, `password` | `200`: `access`, `refresh` |
| POST | `/api/auth/token/refresh/` | JSON: `refresh` | `200`: new `access` and `refresh`; replace both |
| GET | `/api/auth/userDetails/` | Optional query: `fromDate`, `toDate` (`YYYY-MM-DD`) | Account, employee, feature and permission fields; partial JSON example below |
| GET | `/api/auth/profile/` | No parameters documented | Additional employee profile; `id` is employee ID; full schema not specified |
| POST | `/api/auth/logout/` | JSON: `refresh` | `204`, no body |
| POST | `/api/auth/password/change/` | JSON: `current_password`, `new_password` | `200`, all sessions revoked; body not specified |
| GET | `/api/attendance/user/beats/` | No parameters documented; employee comes from token | Plain array of `beatId`, `beatName` |
| GET | `/api/attendance/user/shops/` | No parameters documented; employee comes from token | Plain array of assigned retailer IDs, names, addresses and coordinates |
| POST | `/api/attendance/user/punch/` | Required: `status`, `personId`, `latitude`, `longitude`, `accuracy`; optional/conditional: `beatId`, `retailerId`, `imgpath`, `address`, `simNo` | `201`: `result: DONE`, `punch` object; full nested schema not supplied |
| GET | `/api/attendance/user/today/` | No body or date parameter | Date, latest status, punch times, worked duration, in-progress flag, punches |
| GET | `/api/attendance/user/month/` | Optional query: `month` (`YYYY-MM`); current or past only | Reporting period, summary, working-day equivalents, punch counts and daily records |
| GET | `/api/sales/user/summary/` | Not specified | Selected beat and shop counts; full schema not specified |
| GET | `/api/sales/user/today-shops/` | Query: `search`, `page`, `page_size`; no `tab` | Shops in today's punched beat; pagination envelope and item schema not specified |
| GET | `/api/sales/user/all-shops/` | Query: `search`, `page`, `page_size`; no `tab` | Unique shops across assigned beats; pagination envelope and item schema not specified |
| GET | `/api/sales/user/distributors/` | Query: `search`, `page`, `page_size`; no `tab` | Distributor-type retailers in assigned beats; full schema not specified |
| GET | `/api/sales/user/uncovered-shops/` | Query: `search`, `page`, `page_size`; no `tab` | Assigned shops without own visits this month; full schema not specified |
| POST | `/api/sales/user/visits/` | Payload not specified; see backend `field-sales.md` | Records an actual visit; status and schema not specified |
| GET, POST | `/api/field/user/location-requests/` | Query / creation payload not specified | Own location correction requests; schema not specified |
| GET, POST | `/api/field/user/selfies/` | Query / upload payload not specified | Own selfies; schema not specified |
| GET | `/api/field/user/commands/` | Query not specified | Commands for the employee; schema not specified |
| POST | `/api/field/user/commands/{id}/received/` | Required path: `id`; body not specified | Receipt acknowledgement; status and schema not specified |
| POST | `/api/field/user/commands/{id}/location/` | Required path: `id`; body not specified | Location response; status and schema not specified |

For the four sales list endpoints, parameter defaults, limits and exact response
schemas require the backend's `field-sales.md`. Field activity payloads and
response schemas also need a detailed backend contract before implementation.

## Detailed contracts and integration rules

The following sections preserve the supplied guide's payloads, response examples,
validation rules, lifecycle requirements and backend handoff notes. References to
other Markdown files name backend documents that are not bundled here.

Last updated: 17 November 2026.

This is the mobile integration entry point. It covers the implemented login,
employee home summary, attendance, assigned shops and shop visits. Mobile developers choose the screen layout and which independent endpoints to call. Examples are synthetic, not live data.
Implementation in source does not confirm deployment: obtain the environment's
HTTPS base URL and a test employee account from the backend team before integration.
No credentials or tokens belong in this document.

## 1. Connection and shared rules

- `BASE_URL` is the server origin, without `/api`. Every path below includes `/api`.
- Preserve path casing and trailing slashes, particularly `userDetails/`.
- Send `Accept: application/json`. JSON requests use `Content-Type: application/json`.
- Protected endpoints require `Authorization: Bearer <access_token>`.
- Self-service endpoints determine the employee from the token. Punch submission additionally requires personId matching userDetails.personId; it cannot select another employee.
- Dates use `YYYY-MM-DD`; month filters use `YYYY-MM`.
- Attendance calendar boundaries use India time (`Asia/Kolkata`). Response timestamps
  are ISO 8601 UTC; convert them to India time for display.
- Missing values are `null`, not necessarily zero. Preserve explicit numeric zero.
- Ignore unfamiliar response fields so additive API changes do not break the app.
- `userDetails.id` is the login account ID; `personId` is the employee ID.
- Check `enabledFeatures` from userDetails. Attendance requires `attendance` to be
  enabled. The `/user/` attendance APIs need an active employee, not an MIS permission grant.
- Read the shared API conventions (backend reference: `README.md`) for pagination, permissions and errors
  when integrating other business modules.

## 2. Endpoint checklist

| Method | Path | Mobile use |
|---|---|---|
| POST | `/api/auth/login/` | Sign in |
| POST | `/api/auth/token/refresh/` | Rotate tokens |
| GET | `/api/auth/userDetails/` | Account, permissions and employee home summary |
| GET | `/api/auth/profile/` | Additional employee profile information |
| POST | `/api/auth/logout/` | End this device's session |
| POST | `/api/auth/password/change/` | Change own password |
| GET | `/api/attendance/user/beats/` | List all own active assigned beats for the attendance picker |
| GET | `/api/attendance/user/shops/` | List direct promoter shop assignments |
| POST | `/api/attendance/user/punch/` | Submit attendance |
| GET | `/api/attendance/user/today/` | Today's punch-in/out and latest status |
| GET | `/api/attendance/user/month/` | Month report, working-day equivalents and punch counts |
| GET | `/api/sales/user/summary/` | Selected beat and shop counts |
| GET | `/api/sales/user/today-shops/` | Shops in today's punched beat |
| GET | `/api/sales/user/all-shops/` | Unique shops across all own assigned beats |
| GET | `/api/sales/user/distributors/` | Distributor-type retailers in own assigned beats |
| GET | `/api/sales/user/uncovered-shops/` | Assigned shops without own visits this month |
| POST | `/api/sales/user/visits/` | Record an actual shop visit |

The four Sale list endpoints are independent: no `tab` parameter is required or
returned. Mobile developers choose how and where to display each list. They support
`search`, `page` and `page_size`; see request/response details (backend reference: `field-sales.md`).

Field self-service endpoints also use the `user` path segment:

| Method | Path | Mobile use |
|---|---|---|
| GET, POST | `/api/field/user/location-requests/` | Own location correction requests |
| GET, POST | `/api/field/user/selfies/` | Own selfies |
| GET | `/api/field/user/commands/` | Commands addressed to this employee |
| POST | `/api/field/user/commands/{id}/received/` | Acknowledge command receipt |
| POST | `/api/field/user/commands/{id}/location/` | Answer a location command |

These paths replace the former `me` segment; old paths are not retained as aliases.
Mobile clients must update their endpoint constants. Authentication, employee
ownership and payloads remain unchanged. Field routes require `fieldactivity` readiness.

Additional employee profile fields are available from `/api/auth/profile/`;
see auth reference (backend reference: `auth.md`). That endpoint's `id` is the employee ID, unlike userDetails.

## 3. Login and session lifecycle

### Login

`POST /api/auth/login/` (no bearer token)

```json
{"username": "demo.employee", "password": "<employee-password>"}
```

Success `200`:

```json
{"access": "<access-token>", "refresh": "<refresh-token>"}
```

Call userDetails next. Store tokens in platform secure storage. Access tokens last
15 minutes; refresh tokens last 7 days and rotate on refresh. Do not log credentials.
Login rate limit is 10 requests/minute per client IP.

### Refresh

`POST /api/auth/token/refresh/` (no bearer token)

```json
{"refresh": "<latest-refresh-token>"}
```

Success `200` returns **both** new access and refresh tokens. Replace both together;
the old refresh token cannot be reused. Share a single refresh operation between
concurrent requests. On an authenticated API's 401, refresh once and retry once.
If refresh is rejected, clear the session and return to login. A network outage
does not itself prove that credentials are invalid; offer retry without a refresh loop.

### Logout and password

`POST /api/auth/logout/` with `{"refresh":"<latest-refresh-token>"}` returns `204`
with no body and ends this device's session. Clear local session state; if the
request fails, do not claim that server revocation succeeded.

`POST /api/auth/password/change/` requires bearer auth and this body:

```json
{"current_password": "<current-password>", "new_password": "<new-password>"}
```

Success `200` revokes all sessions; show login again. Detailed errors and validation
rules are in auth.md (backend reference: `auth.md`). Public registration is disabled.

## 4. Employee home: userDetails

`GET /api/auth/userDetails/`

Optional `?fromDate=2026-11-01&toDate=2026-11-12`. The target month follows `toDate`.
By default `toDate` is today, so targets are for the current month. The reporting
start defaults to the month's first day; on the first day of a month the legacy
rule uses the previous month's first day. Total beat shops are not date-filtered.

Employee-related fields (the full response also contains account and access fields):

```json
{
  "id": 12,
  "username": "demo.employee",
  "personId": 25,
  "personName": "Demo Employee",
  "personTypeId": 1,
  "personType": "SO",
  "fieldMode": "beat",
  "groupId": 2,
  "group": "GT",
  "distanceAllowed": 300,
  "totalShops": 150,
  "assignedShops": 40,
  "shopsCovered": null,
  "shopsProductive": null,
  "targetMonth": "2026-11-01",
  "fromDate": "2026-11-01",
  "toDate": "2026-11-12"
}
```

| Field | Contract |
|---|---|
| `personId`, `personName` | Employee identity; account-only administrators have nullable employee fields |
| `personTypeId`, `personType` | Nullable employee type ID/name |
| `fieldMode` | `beat`, `direct_shop`, `punch_only` or `web`; decides the attendance flow (section 5). `web` means no app attendance. Null for an account without an employee |
| `groupId`, `group` | Nullable business group ID/name; separate from permission `groups` |
| `distanceAllowed` | Nullable configured distance in metres; not proof that the punch API enforces a radius |
| `totalShops` | Distinct active retailers in active assigned beats, with active mappings |
| `assignedShops` | Monthly `tbl_productiveShopTarget.targetShops`; missing target is null, explicit zero is 0 |
| `shopsCovered`, `shopsProductive` | Null pending profile reporting integration and actual sales implementation; display an unavailable state |

Beats/targets unavailable on the server produce null corresponding counts. Other
existing fields include `full_name`, `groups`, `permissionCodes`,
`applicationPermissionCodes`, `enabledFeatures`, `access_version` and record scope.
See complete userDetails contract (backend reference: `auth.md#5-userdetails`) before building permission-gated screens.

## 5. Submit attendance

`POST /api/attendance/user/punch/`

```json
{
  "status": "P",
  "personId": 25,
  "beatId": null,
  "retailerId": null,
  "imgpath": null,
  "latitude": "30.7046",
  "longitude": "76.7179",
  "accuracy": "12.5",
  "address": "Example shop address"
}
```

| Input | Required | Meaning |
|---|---|---|
| `status` | Yes | P, NOON, EOD, HD, A or WO |
| `personId` | Yes | Integer matching the signed-in employee (userDetails.personId, not account id) |
| `latitude`, `longitude` | Yes | Nonblank strings, maximum 50 characters each |
| `accuracy` | Yes | Nonblank, non-null string, maximum 100 characters; zero is valid |
| `address`, `simNo` | No | Strings, maximum 200 characters each |
| `retailerId` | No | Active retailer ID within the organization |
| `beatId` | No | Own active beat ID; submitting it also schedules that beat for today |
| `imgpath` | No | Multipart file: PNG/JPEG/WEBP, maximum 5 MB |

For a selfie use multipart/form-data and let the HTTP library generate its boundary.
The server checks personId against the token and sets the timestamp; unknown input fields are rejected.
Optional beatId, retailerId and imgpath can be omitted or JSON null. For multipart,
omit empty fields or send an empty string. imgpath is the uploaded file itself,
not a phone path, remote URL or base64 string. The stored filename is returned as
punch.imagePath. Legacy beat/retailer/image names are supported as aliases; send
only one name for each value. personId and accuracy are required for all callers. Attendance
is recorded at submission time: do not queue offline punches as historical attendance.

Success is `201`, with `{"result":"DONE","punch":{...}}`. The `punch` object
contains its ID, employee, timestamp, status, location, version and image metadata;
see the full punch response (backend reference: `attendance.md`).

| Punch status | Meaning |
|---|---|
| P | Present / punch-in |
| NOON | Midday punch |
| EOD | End of day / punch-out |
| HD | Half day |
| A | Absent |
| WO | Week off |

Duplicate status on the same India-time day is rejected. EOD requires P first;
A after P, and P/EOD after A, are rejected. On uncertain network delivery, read
today's attendance before resubmitting; a duplicate response is not a new success.
After a successful punch, reload today and the month report.

### SO and promoter flow

1. Read userDetails for personId and personType.
2. For an SO tapping Present, call `GET /api/attendance/user/beats/`. It returns a
   plain, unpaginated array of all active beats owned by that employee, ordered by
   name then ID, without requiring MIS beat-view rights. It is not limited to
   today's scheduled beats. Empty assignments return `[]`; unavailable beats return 403.
3. Display beatName in the app; submit the selected beatId with status P and the
   five required fields. A beat that was reassigned/deactivated before saving is rejected.
4. A promoter can skip the beat picker, fetch `/api/attendance/user/shops/`, select a shop and submit retailerId and a selfie file
   under imgpath, with beatId omitted/null. Retailer must be active in the organization.
5. The person type's `fieldMode` decides the flow and the API enforces it (BE-149):
   `beat` needs beatId on P; `direct_shop` needs an assigned retailerId and a selfie on P;
   `punch_only` takes neither; `web` cannot punch from the app. See the
   attendance reference (backend reference: `attendance.md#1-post-apiattendanceuserpunch`) for the error bodies.
   Show the beat picker only for `beat` and the shop list only for `direct_shop`.

Example assigned-beat response:

```json
[{"beatId": 101, "beatName": "Monday route"}, {"beatId": 102, "beatName": "Market route"}]
```

## 6. Today's attendance

`GET /api/attendance/user/today/` (no body or date required)

Example completed day:

```json
{
  "date": "2026-11-12",
  "status": "EOD",
  "punchIn": "2026-11-12T04:00:00Z",
  "punchOut": "2026-11-12T13:15:00Z",
  "workedMinutes": 555,
  "workedHours": "9:15",
  "inProgress": false,
  "punches": [
    {"id": 101, "status": "P", "timeStamp": "2026-11-12T04:00:00Z", "latitude": "30.7046", "longitude": "76.7179", "address": null, "retailer": null, "hasImage": false},
    {"id": 102, "status": "EOD", "timeStamp": "2026-11-12T13:15:00Z", "latitude": "30.7046", "longitude": "76.7179", "address": null, "retailer": null, "hasImage": false}
  ]
}
```

`status` is the latest punch code. With no punches, status/times/worked duration are
null, inProgress is false and punches is empty. After P and before EOD, punchOut
is null and inProgress is true; worked time is calculated up to the request time.

## 7. Monthly person report

`GET /api/attendance/user/month/` defaults to this month through today.
`GET /api/attendance/user/month/?month=2026-10` selects a past month in full.
Future months or malformed months return 400. This is not a paginated response.

| Field | Meaning |
|---|---|
| `personId`, `personName` | Signed-in employee |
| `month`, `fromDate`, `toDate` | Effective India-time reporting period |
| `reportDays` | Number of calendar days included |
| `summary` | Day counts: present, halfDay, absent, weekOff, holiday, casualLeave, notMarked |
| `presentWorkingDays` | Present + halfDay × 0.5; a number that may have a fractional part |
| `punchCounts` | Actual record counts keyed by P, NOON, EOD, HD, A, WO; all six keys included with zero when unused |
| `totalPunches` | Sum of punchCounts |
| `days` | Chronological daily attendance records |

For example, 8 present days and 2 half days yield 9 presentWorkingDays. This is
an attendance equivalent, not scheduled working days or a payroll entitlement.
An employee can have several punches on one day: punch counts are not day counts.
Historical unrecognized punch codes, if present, also appear in punchCounts.

Example single entry inside `days`:

```json
{
  "date": "2026-11-12",
  "status": "P",
  "source": "punch",
  "dayStatus": null,
  "comment": null,
  "punchIn": "2026-11-12T04:00:00Z",
  "punchOut": "2026-11-12T13:15:00Z",
  "workedMinutes": 555,
  "workedHours": "9:15",
  "punches": ["P", "EOD"],
  "punchDetails": [
    {"id": 101, "status": "P", "timeStamp": "2026-11-12T04:00:00Z"},
    {"id": 102, "status": "EOD", "timeStamp": "2026-11-12T13:15:00Z"}
  ]
}
```

Monthly `status` is the resolved **attendance-day status**, unlike today's latest
punch status. MIS day corrections take precedence (source audit). Otherwise HD,
P, WO, A are checked in that order. NOON/EOD alone do not mark the day present.
MIS corrections affect summary/working days, not the actual punch counts.
No records means notMarked, not absent. Weekly offs and holidays are counted from
records, not automatically inferred from a calendar. Monthly worked time needs a
completed punch pair; use today for live elapsed hours.

## 8. Error handling

Errors may be field dictionaries, detail strings or objects with a code. Handle
the HTTP status first, then display field messages or detail without assuming one shape.

| HTTP/code | Mobile handling |
|---|---|
| 400, field errors | Show validation messages; fix input before retrying |
| 400 `already_done` | Show existing punch information, refresh today's data |
| 400 `already_present` / `already_absent` | Show the conflicting attendance state |
| 400 `mark_present_first` | Require punch-in before punch-out |
| 400 `inactive_employee` | Show the employee-state error |
| 401 | Refresh once; rejected refresh ends the local session |
| 403 `feature_unavailable` | Feature not activated on this server |
| 403 `no_employee_profile` | Active employee link missing; contact administrator |
| 403 `field_app_not_allowed` | Person type is web only; hide app attendance |
| 403 `field_mode_mismatch` | Beat picker or shop list called for the wrong field mode |
| Other 403 | Access denied; do not retry indefinitely |
| 429 | Respect Retry-After when provided; avoid immediate retry loops |
| Network/5xx | Show retry state; do not report an uncertain punch as saved |

Examples:

```json
{"code":"mark_present_first","detail":"FIRST MARK PRESENT"}
```

```json
{"month":["Choose the current or an earlier month."]}
```

## 9. Other modules and known gaps

For later screens use the maintained module references: beats (backend reference: `beats.md`),
retailers (backend reference: `retailers.md`), items (backend reference: `items.md`), targets (backend reference: `targets.md`),
notifications and native device registration (backend reference: `notifications.md`),
tickets (backend reference: `tickets.md`) and approvals (backend reference: `approvals.md`). These have separate feature,
permission and record-scope requirements; not every account can call them.

The SO Sale workspace and visit API (backend reference: `field-sales.md`) provides assigned shops,
distributor subsets and monthly uncovered shops. Actual sales orders and productive
sales counts remain unimplemented. userDetails shopsCovered and shopsProductive
remain null pending reporting integration; use workspace counts for shop coverage.
Do not use the legacy sales APIs (backend reference: `legacy-sales.md`) as the new DSR sale workflow.
Assigned-shop targets are allocations, not a list of retailer IDs.

## 10. Developer handoff and maintenance

Integration acceptance checklist:

- Confirm deployment/base URL and enabled attendance feature with the backend team.
- Test login, concurrent token refresh, logout and expired/revoked sessions.
- Verify account ID versus employee ID and group versus permission groups.
- Test missing target versus explicit zero, and unavailable sales counts.
- Test no punch, P, NOON, EOD, duplicate punch, rejected EOD and selfie upload.
- Test today's display around India midnight and conversion of UTC timestamps.
- Test month start, past/leap months, invalid/future month and empty report.
- Test half days, MIS override, notMarked days and day counts versus punch counts.
- Verify one employee cannot select another employee through a self-service API.
- Test network timeout during submission and refresh before retrying.

Update this guide and the relevant detailed module reference in the same change
whenever a mobile API is added or its request, response, permissions or errors change.
Keep examples synthetic and name unfinished features explicitly. Record each change
below. Deployment and device acceptance are separate from local automated tests.

### Backend-reported change history

| Date | Change | Verification/status |
|---|---|---|
| 2026-11-17 | Person type field mode: userDetails `fieldMode`; punch, beat picker and shop list enforce it | Breaking for clients that punched without beat/shop/selfie; masters.0007 must be applied before restart. 818 backend and 447 frontend tests passed |
| 2026-11-12 | Independent today-shops, all-shops, distributors and uncovered-shops endpoints | No tab parameter or response field needed; existing combined route retained for compatibility |
| 2026-11-12 | SO Sale workspace, explicit shop visits and persisted attendance beat | See field-sales.md for permissions, assignment rules, payloads and migrations |
| 2026-11-12 | Punch requires status/personId/latitude/longitude/accuracy; nullable beatId/retailerId/imgpath and own-beat picker added | Breaking required-field change; imgpath is a multipart file, not a path |
| 2026-11-12 | Self-service attendance and field routes renamed from `me` to `user` | Breaking URL change; update mobile endpoint constants |
| 2026-11-12 | userDetails employee summary and monthly assigned-shop target | Backend/frontend regression passed; no migration required |
| 2026-11-12 | Existing punch/today mobile endpoints reviewed | 15 attendance tests passed at review |
| 2026-11-12 | Month report: working-day equivalents, punch counts and daily timestamps | 17 attendance tests; full suite 766 passed/7 PostgreSQL skips; frontend 447 passed; build passed |
| 2026-11-12 | Dedicated mobile integration/handoff guide | Documentation checked against local implementation; deployment and real-device acceptance not verified |

## Promoter assigned shops

`GET /api/attendance/user/shops/` (Bearer token) returns the signed-in employee's
active direct assignments from `retailers.tbl_promoterShopMap`. No MIS view grant
or personId query is needed. It returns all assigned shops as a plain array,
ordered by retailerName then ID:

```json
[{"retailerId": 101, "retailerName": "Example store", "address": "Market road", "latitude": "30.7046", "longitude": "76.7179"}]
```

Only active, non-deleted shops and mappings within the employee's organization
are included. No assignments returns `[]`. Address/coordinates may be null. An
attempt to select another person via query parameters does not change the caller.
Unavailable attendance/retailers or unapplied mapping migration returns 403.
Select retailerId from this response and submit it to `/api/attendance/user/punch/`
with the required attendance fields and optional imgpath selfie, without beatId.
Since BE-149 the punch API accepts a retailerId only for `direct_shop` employees and
only for one of their own active assignments.

The NEW table uses NEW employee and retailer IDs. OLD tbl_promoterShopMap structure
and data could not be verified due to an untrusted SQL Server certificate chain;
no OLD rows have been imported. This work adds the mapping model and read endpoint,
not a new MIS assignment editor or write endpoint. Until assignments are populated
through a reviewed workflow/import, the mobile list is empty.

Promoter assignment delivery (12 November 2026): model/migration and own-shop reader
added; 774 backend tests passed with 7 PostgreSQL-specific skips, and 447 frontend
tests plus build passed. The configured dsr_next migration was applied and retailers
schema placement verified separately. API code deployment and real-device testing
remain separate; no OLD data or assignment records were imported.
