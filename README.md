# PW Tender Application

Flutter desktop application for creating projects, calculating tender costs and tonnage, reviewing project details, and producing Excel and PDF reports. The main target is Windows.

## What the application does

The app keeps project information and calculator entries connected. A user can create a project, add steel and purlin take-off entries, add other scope costs, then review the combined tender in **Project Cost Summary**. Admins maintain the shared section catalogues, rate cards and cost matrix that the calculators use.

## Main workflow

1. Sign in. Admin accounts open the admin area. Other accounts open the project dashboard.
2. Create a project with its name, ID, status and other project details.
3. Add the project's steel take-off on **Steel Tonnage**. Select steel sections and enter member quantities and dimensions. Save rows against a project.
4. Add purlin entries on **Purlins**. Choose a section and enter the take-off values. The calculator uses project installation settings and the section catalogue.
5. Add non-steel scope on **Additional Items** and other allowances on **Extra Costs**.
6. Review the combined figures on **Project Cost Summary**. The overview combines the calculated lines and configured margins. Some summary lines and offshore rates can be entered or overridden there.
7. Export a project or a selection of projects as Excel or PDF.

## User pages

| Page | What it is for |
| --- | --- |
| **Dashboard** (route /dashboard) | Project status and size overview, tender summary panels, charts and recent activity. |
| **Create Project** (route /create-project) | Create a project and enter its identifying, status, team, date, scope and location information. The completion dialog can continue to the steel calculator for the new project. |
| **Project Details** (route /projects) | Search and filter the project list, expand project cards, inspect project fields and commercial totals, edit project details, open comments and review revisions. |
| **Steel Tonnage** (route /steel) | Enter and save steel take-off rows, calculate member weights and costs, select a project, and review its live totals. |
| **Purlins** (route /purlins) | Enter and save purlin rows, calculate lengths, tonnage, supply and installation costs, and set the project's installation rate and purlin factor. |
| **Additional Items** (route /additional-items) | Add and calculate project scope items using the available item catalogue and project-specific inputs. |
| **Extra Costs** (route /extra-costs) | Enter and save the project's extra allowances and related quantities and rates. |
| **Project Cost Summary** (route /project-cost-summary) | See the tender overview and expandable cost schedules for the selected project. Export the summary from this page. Editable tender lines and offshore rates are saved with that project's summary inputs. |
| **History Log** (route /history-log) | Review recorded application activity and export the log to Excel. |
| **Export Excel** (route /export-excel) | Select one project or all projects, choose report sections, and create a formatted workbook. |
| **Export PDF** (route /export-pdf) | Select a project scope and report sections to create a PDF report. |
| **Settings** (route /settings) | Choose dark or light appearance, select an accent colour, set application-wide zoom from 10% to 200%, and change your password. Preferences are saved locally. |

The main navigation labels are defined in [shared_sidebar_items.dart](lib/core/widgets/shared_sidebar_items.dart). Project-specific calculator pages can be opened with a project key, for example /steel?projectKey=PROJECT_KEY.

### Project Cost Summary

The summary contains the following schedules:

- **Drafting & Prelims**
- **Hot Rolled Steel Supply**
- **Site Installation**
- **Cold Rolled Steel Supply**
- **Additional Scope Items**

The page groups the tender overview with the steel and additional-scope schedules on the left, and the remaining schedules alongside them on wider windows. Narrow windows stack the content. Summary tables can scroll horizontally to retain their columns.

The tender total is calculated from the schedule totals, including their configured margins. Individual summary lines may be overridden with a saved quantity and rate. Choosing **Use calculator value** removes that line override. Offshore fabrication and installation rates are entered separately. If an offshore schedule has unpriced lines, its displayed offshore total covers only the priced portions and the page indicates that rates are incomplete.

The **Commercial** fields in Project Details use the same summary data:

- **HRS** is hot rolled steel tonnage.
- **CRS** is purlin tonnage.
- **Local Price** is the local tender total.
- **Rate Per Ton** is local tender total divided by combined HRS and CRS tonnage.
- **OS Price** stays at zero until an offshore fabrication rate is explicitly saved on the Project Cost Summary page. Once set, it displays the calculated offshore total.

These values update from the project summary provider. The persisted project fields remain part of the project model, while the displayed commercial figures are derived from the current calculator and tender inputs.

## Admin pages

Admin routes require an admin account. Non-admin users are redirected to the dashboard when they open an /admin route.

| Admin page | What it is for |
| --- | --- |
| **Users** (route /admin) | Search and filter user accounts, create and edit accounts, enable or disable users, and reset passwords. |
| **Steel Rate Card** (route /admin/steel-rate-card) | Maintain the steel section catalogue, including section data used by the steel calculator. Supports entry and bulk import. |
| **Purlins Section Management** (route /admin/purlin-sections) | Maintain the purlin section catalogue and bulk import section data. |
| **Cost Matrix** (route /admin/cost-matrix) | Edit the shared tonnage bands, percentages and rates used to calculate tender costs. |
| **Admin Settings** (route /admin/settings) | Manage admin appearance and password, and download a workbook containing application data such as summaries, project details, calculator rows, cost matrix and activity history. |

## Routes that are placeholders

These routes currently open a **Coming Soon** screen rather than a working calculator or report:

- /purlins/details
- /additional-items/details
- /extra-costs/details
- /project-cost-summary/details
- /pms

## How the data and calculations fit together

The project summary provider combines saved project rows and the current shared and project settings to calculate a live project summary. Project Cost Summary uses the tender summary calculation to build schedules from those calculator results, saved tender line overrides and offshore rates.

Steel and purlin calculators calculate quantities and costs from their respective section catalogues. The cost matrix supplies shared rate bands and percentages. Project-specific settings can adjust calculations such as purlin installation rate, purlin factor and steel rates.

Project and user repositories use Firebase Firestore implementations. Authentication is handled by the local authentication repository using user records and password hashes from the user repository. Remembered session, theme, accent and zoom preferences use local SharedPreferences. Firebase initialization is attempted when the app starts.

## Code map

| Directory | Responsibility |
| --- | --- |
| lib/core/ | App shell, navigation, Riverpod providers, themes, shared widgets and utilities. |
| lib/data/models/ | Project, user, activity and other persisted data models. |
| lib/data/repositories/ | Firebase and local data access implementations. |
| lib/domain/ | Steel, purlin, additional-item, extra-cost and tender calculation logic. |
| lib/features/ | Screens and widgets, grouped by application feature. |
| lib/features/project_cost_summary/ | Tender summary screen and its per-project Excel/PDF generation. |
| lib/features/exports/ | Multi-project report selection, saved-summary loading and Excel/PDF writers. |
| lib/core/routing/app_router.dart | Route definitions, login redirection and admin route guard. |

## Run the application

Install Flutter with the Windows desktop toolchain, then run:

    flutter pub get
    flutter run -d windows

Firebase client options are in [firebase_options.dart](lib/firebase_options.dart). Use the project's configured Firebase environment for data-backed work.

## Related documentation

- [Project Cost Summary details](README_PROJECT_COST_SUMMARY.md)
- [Steel implementation notes](README_STEEL_IMPLEMENTATION.md)
- [Firebase integration notes](README_FIREBASE_INTEGRATION.md)
- [Login system notes](README_LOGIN_SYSTEM.md)
