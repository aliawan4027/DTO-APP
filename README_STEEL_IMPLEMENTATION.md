# Steel Tonnage Module Implementation Status

## Completed (PART 1: DOMAIN - Pure Dart)

### Models (Immutable, copyWith, toMap/fromMap)
- ✅ `lib/domain/steel/steel_section.dart` - SteelSection model with designation, kgPerM, areaPerM, matType, ratePerTonne
- ✅ `lib/domain/steel/steel_rates.dart` - SteelRates with all 24 rate parameters
- ✅ `lib/domain/steel/steel_row.dart` - SteelRow with inputs map, calculated snapshot, version control
- ✅ `lib/domain/steel/steel_entry.dart` - SteelEntry metadata model
- ✅ `lib/domain/steel/calculated_row.dart` - CalculatedRow with all 23 calculated fields in exact order

### Calculators (Pure Dart, Fully Unit Tested)
- ✅ `lib/domain/steel/steel_calculator.dart` - SteelCalculator.calculate() with exact formulas
  - Number parsing (strips $, ,, %, spaces)
  - Material type detection (plate vs non-plate)
  - All 23 calculated fields
  - CHECK state with Needs hints for missing preconditions
  - Fixture test passes: 360 UB 51, qty 2, length 14.280, treatment 1
  
- ✅ `lib/domain/steel/steel_summary_calculator.dart` - SteelSummaryCalculator.summarise()
  - Black Steel totals (mass, zpMass, hdgMass, ps3Mass)
  - Processed Steel costs (material, bolts, fabrication, etc.)
  - Waste calculation (material * waste%)
  - Handling (per tonne or fixed)
  - Welding test, touch-up, margin calculations
  - Installation path
  - Offshore path
  - Rate per ton

### Tests
- ✅ `test/domain/steel/steel_calculator_test.dart` - 6 test cases all passing
  - Fixture test with exact values from spec
  - No section selected shows CHECK
  - Qty = 0 shows CHECK for mass-dependent fields
  - h/mem override works
  - Treatment g (HDG short) adds galv cost
  - Treatment d (HDG double) adds galv cost with long rate

## Completed (PART 2: DATA LAYER - Repositories)

### Abstract Repositories
- ✅ `lib/data/repositories/steel_repository.dart` - SteelRepository abstract interface
- ✅ `lib/data/repositories/steel_section_repository.dart` - SteelSectionRepository abstract
- ✅ `lib/data/repositories/steel_rates_repository.dart` - SteelRatesRepository abstract

### Local Implementations
- ✅ `lib/data/repositories/local_steel_repository.dart` - LocalSteelRepository (in-memory)
  - watchEntries(projectKey) stream
  - watchRows(projectKey) stream
  - saveEntry() with version tracking
  - updateRow() with concurrency check
  - pageRows() with cursor pagination, filters
  
- ✅ `lib/data/repositories/local_steel_section_repository.dart` - LocalSteelSectionRepository
  - watchAll() stream
  - 12 default sections seeded (150 UB 14, 360 UB 51, etc.)
  
- ✅ `lib/data/repositories/local_steel_rates_repository.dart` - LocalSteelRatesRepository
  - watchFor(projectKey) merged stream (defaults + overrides)
  - setOverrides() / clearOverrides()

### Providers
- ✅ `lib/core/providers/steel_providers.dart` - Riverpod providers
  - appEnvironmentProvider (AppEnvironment enum)
  - steelRepositoryProvider, steelSectionRepositoryProvider, steelRatesRepositoryProvider
  - Streams for entries, rows, sections, rates (family providers)

## Completed (PART 3: ROUTING)

- ✅ Updated `lib/core/routing/app_router.dart`:
  - Added route `/steel` → SteelTonnageScreen
  - Added route `/steel/details` → SteelTonnageDetailsScreen
  - Added route `/steel/view/:entryId` → SteelTonnageViewScreen

## Placeholder Screens (To Be Implemented)

- ✅ `lib/features/steel/presentation/steel_tonnage_screen.dart` - Placeholder
- ✅ `lib/features/steel/presentation/steel_tonnage_details_screen.dart` - Placeholder
- ✅ `lib/features/steel/presentation/steel_tonnage_view_screen.dart` - Placeholder

## TODO (PART 3: UI PAGES - HIGH PRIORITY)

### Steel Tonnage Page (/steel) - 2-column layout with sticky Live Summary
1. **Header**: "PRECISE WAY ENGINEERING", "Steel Tonnage", Project dropdown
2. **Calculator Card**:
   - Sticky toolbar with "+Add row", "Save entry" buttons
   - ONE sticky column header: # | MEMBER ID | DRG NO. | SECTION | QTY | MASS (T) | COST $ | ACTIONS
   - Row cards (collapsed/expanded):
     - Collapsed: badge | Member ID | Drg No. | Section | Qty | Mass | Cost | actions
     - Expanded: IDENTIFICATION (Member ID, Drg No., Rev, Remark) | SECTION (Steel Section picker, Treatment) | QUANTITIES (QTY, Unit Length, Unit Width) | ADD-ONS (Grout, HD Bolts, etc.) + CALCULATED section (auto-fit grid of 23 fields)
   - Flash yellow on input change
   - Save entry validation
3. **Saved Entries Card**:
   - Same column header + row cards (collapsed by default)
   - Edit/View/Delete actions
   - Inline edit with Save/Cancel + revision dialog
4. **Live Summary Card** (sticky on >=1280px width, below on <1280px):
   - Black Steel group (collapsed)
   - Processed Steel group (collapsed)
   - Installation group (collapsed)
   - Proportion bar + Grand Total

### Steel Tonnage Details Page (/steel/details) - read-only with export
1. **Filters card**: Project dropdown, Search, Rev filter, Status legend
2. **Column header with PROJECT added**: # | PROJECT | MEMBER ID | DRG NO. | SECTION | QTY | MASS (T) | COST $ | ACTIONS
3. **Row cards** (read-only, same body as calculator):
   - Card tinted by project status (StatusTint)
   - Edit action triggers edit mode
4. **Export Excel button** (save dialog, .xlsx with styled header, frozen rows)
5. **Pagination**: "Load more" button, 50 rows/page

### Steel Tonnage View Page (/steel/view/:entryId)
1. **Back link** to /steel
2. **Live Summary** (read-only, for that entry's project)
3. **All rows** (read-only, all expanded)
4. **Edit entry button** → goes to /steel with entry loaded

## TODO (PART 4: PROJECT COST SYNC & REVISIONS)

1. Create `ProjectCostService.recompute(projectKey)`:
   - Sum all saved steel rows via SteelSummaryCalculator
   - Update project fields: localPrice, osPrice, hrs, ratePerTon, zp, hdg via ProjectRepository.update()
   
2. Add optional `revisionMode` parameter to ProjectRepository.update():
   - `auto` (default): current behaviour
   - `create`: create new revision letter
   - `skip`: update cost in-place without revision
   
3. First save: no revision (rev A is starting point)
4. Later saves: show dialog "Cost values changed. Choose..." with Save/Create revision options
5. Activity logging per save and per inline row edit

## TODO (PART 5: FIREBASE SETUP)

1. Add `firebase_core` and `cloud_firestore` dependencies (Windows support)
2. Create `lib/firebase_options.dart` handling (already exists)
3. Create Firestore implementation:
   - `lib/data/repositories/firestore_steel_repository.dart`
   - `lib/data/repositories/firestore_steel_section_repository.dart`
   - `lib/data/repositories/firestore_steel_rates_repository.dart`
4. Firestore schema:
   - `projects/{projectKey}/steelEntries/{entryId}` (meta + totalsSnapshot)
   - `projects/{projectKey}/steelEntries/{entryId}/rows/{rowId}` (one per row)
   - `settings/steelSections/{designation}` (master)
   - `settings/rates` (global defaults)
   - `projects/{projectKey}/rateOverrides/current` (per-project overrides)
   - Composite indexes: projectKey+orderIndex, drawingRev+projectKey+orderIndex, searchTokens+projectKey
5. Offline persistence handling
6. WriteBatch chunking (400 ops max)
7. Create FIREBASE_SETUP.md documentation
8. Create firestore.rules (dev rules with expiry + production outline)
9. Create firestore.indexes.json

## Verification Needed

- [ ] No RenderFlex overflow at 1100x650, 1366x768, 1920x1080, 2560x1440, 3840x2160
- [ ] Create Project unchanged
- [ ] User Dashboard unchanged
- [ ] Project Details unchanged
- [ ] Login unchanged
- [ ] Admin unchanged
- [ ] App shell sidebar unchanged
- [ ] Widget tests for column hiding logic
- [ ] Widget tests for inline edit revision dialog
- [ ] Widget tests for export Excel
- [ ] Repository contract tests with Firestore fake
- [ ] No projectKey in existing projects (backward compat check)

## Project Key Generation

When a project is created, it needs a `projectKey` (UUID, immutable). Two options:
1. Auto-generate in ProjectRepository.create() if missing
2. Generate in Create Project UI before save

This ensures steel rows can reference the project reliably for multi-project queries.

## Files Created

Domain (pure Dart):
- lib/domain/steel/steel_section.dart (115 lines)
- lib/domain/steel/steel_rates.dart (177 lines)
- lib/domain/steel/steel_row.dart (103 lines)
- lib/domain/steel/steel_entry.dart (53 lines)
- lib/domain/steel/calculated_row.dart (170 lines)
- lib/domain/steel/steel_calculator.dart (220 lines)
- lib/domain/steel/steel_summary_calculator.dart (295 lines)

Repositories:
- lib/data/repositories/steel_repository.dart (61 lines)
- lib/data/repositories/steel_section_repository.dart (11 lines)
- lib/data/repositories/steel_rates_repository.dart (20 lines)
- lib/data/repositories/local_steel_repository.dart (120 lines)
- lib/data/repositories/local_steel_section_repository.dart (95 lines)
- lib/data/repositories/local_steel_rates_repository.dart (120 lines)

Providers & Routing:
- lib/core/providers/steel_providers.dart (60 lines)
- lib/core/routing/app_router.dart (updated)

UI Placeholders:
- lib/features/steel/presentation/steel_tonnage_screen.dart
- lib/features/steel/presentation/steel_tonnage_details_screen.dart
- lib/features/steel/presentation/steel_tonnage_view_screen.dart

Tests:
- test/domain/steel/steel_calculator_test.dart (160 lines, 6 tests all passing)

## Notes for Continuation

1. The domain layer is complete and unit-tested. All calculations match the spec exactly.
2. The repository pattern is in place for both local and future Firebase implementations.
3. Routes are wired up and the app compiles.
4. Focus next on:
   a. Building the Steel Tonnage page UI with responsive grid layout
   b. Implementing the calculator card with live updates and flashing
   c. Implementing the Live Summary card with collapsible groups
   d. Adding Details page with filtering, pagination, and export
   e. Setting up Firebase when needed

5. Use design tokens (AppTheme) for all colors, spacing, fonts.
6. Use responsive.dart helper for breakpoints (1280px, 1920px, etc.).
7. Keep widgets <300 lines by splitting into smaller components.
8. All calculations in domain layer, no Flutter imports there.

## Status

✅ PART 1: DOMAIN COMPLETE
✅ PART 2: REPOSITORIES COMPLETE
✅ PART 3: ROUTING & PLACEHOLDER UI COMPLETE
⏳ PART 3: UI IMPLEMENTATION IN PROGRESS
⏳ PART 4: PROJECT COST SYNC & REVISIONS
⏳ PART 5: FIREBASE SETUP
⏳ TESTS: Widget tests & integration tests pending
