# Steel Calculator - End-to-End Testing Checklist

## 🎯 Purpose

This checklist ensures all features of the redesigned Steel Tonnage Calculator work correctly in production scenarios.

---

## ✅ Pre-Testing Setup

- [ ] Ensure Flutter is up to date
- [ ] Run `flutter pub get`
- [ ] Run `flutter clean` if needed
- [ ] Clear local database/storage
- [ ] Have test project data ready
- [ ] Have steel sections Excel file loaded
- [ ] Review `STEEL_CALCULATOR_PROGRESS.md` for context

---

## 📋 Test Cases

### **TC-01: Project Selection**

**Steps:**
1. Launch application
2. Navigate to Steel Tonnage Calculator
3. Verify "Select a saved project to begin" message shown
4. Click project dropdown
5. Select a test project

**Expected Results:**
- [ ] Dropdown shows all available projects
- [ ] Selected project appears in dropdown
- [ ] Project Rate Configuration panel appears below selector
- [ ] Calculator becomes visible
- [ ] One blank row is added automatically

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-02: Project Rate Configuration**

**Steps:**
1. With project selected, locate "Project Calculation Rates" panel
2. Verify default values are shown:
   - Weld Allowance: 1.5
   - Processing Rate: 300
   - Total Hrs: 20
   - Indirect Cost: 450
3. Click "Edit Rates" button
4. Change Weld Allowance to 2.0
5. Click "Reset to Defaults"
6. Verify values return to defaults
7. Change Processing Rate to 350
8. Click "Save Rates"

**Expected Results:**
- [ ] Default values display correctly
- [ ] Edit button enables editing mode
- [ ] Fields become editable in edit mode
- [ ] Reset button restores all defaults
- [ ] Save button shows loading state
- [ ] Success message appears: "Project rates updated successfully"
- [ ] Values persist after page refresh

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-03: Input Validation - Calculate Button**

**Steps:**
1. In blank row, click "Calculate" button
2. Verify button is grey
3. Verify error message appears
4. Select Section: "150x50x6 RHS"
5. Verify button still grey
6. Enter Qty: 5
7. Verify button still grey
8. Enter Length: 3.5
9. Verify button turns blue
10. Click "Calculate"

**Expected Results:**
- [ ] Grey button when fields missing
- [ ] Error SnackBar shows: "Please fill in Section, Qty (>0), and Length (>0) before calculating"
- [ ] Button turns blue when all required fields filled
- [ ] Calculation proceeds when valid
- [ ] Calculated table appears below row

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-04: Calculation Accuracy**

**Test Data:**
- Section: 150x50x6 RHS
- Qty: 10
- Length: 6.0 m
- Treatment: 1 Coat

**Steps:**
1. Enter test data
2. Click "Calculate"
3. Review calculated values in table

**Expected Results (verify formulas):**
- [ ] S Length = 10 × 6.0 = 60.0
- [ ] Kg/m = from steel section data
- [ ] Mass(T) = (Kg/m × 60) / 1000
- [ ] Mass(T) Incl W = Mass(T) × 1.5 (or project rate)
- [ ] Material Cost = Rate per tonne × Mass(T) Incl W
- [ ] Bolts = 250 × Mass(T)
- [ ] Processing = 300 × Mass(T) (or project rate)
- [ ] Total Hrs = Mass(T) × 20 (or project rate)
- [ ] Fabrication = Total Hrs × 100
- [ ] 1 Coat = 750 × Mass(T)
- [ ] Indirect = Mass(T) × 450 (or project rate)
- [ ] Delivery Load = Mass(T) / 8
- [ ] Cost = sum of all cost components

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-05: Edit Calculated Row**

**Steps:**
1. With calculated row visible, click "Edit" button
2. Verify calculated table disappears
3. Change Qty from 10 to 15
4. Verify "Calculate" button appears
5. Click "Calculate"
6. Verify new calculated values

**Expected Results:**
- [ ] Edit button hides calculated table
- [ ] Input fields become editable
- [ ] Calculate button appears when editing
- [ ] Values recalculate correctly with new data
- [ ] All formulas update properly

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-06: Multiple Rows**

**Steps:**
1. Click "Add Row" button
2. Fill Row 1 with valid data, calculate
3. Fill Row 2 with valid data, calculate
4. Fill Row 3 with partial data (no length)
5. Verify Row 3 Calculate button is grey
6. Check Live Summary updates

**Expected Results:**
- [ ] "Add Row" creates new blank row
- [ ] Each row calculates independently
- [ ] Invalid row (Row 3) shows grey button
- [ ] Live Summary updates with Row 1 & 2 only
- [ ] Grand Total reflects Row 1 & 2 (not Row 3)

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-07: Save Entry Validation**

**Steps:**
1. With 3 rows (2 valid, 1 invalid) from TC-06
2. Check "Save Entry" button state
3. Verify button is enabled (blue)
4. Click "Save Entry"
5. Check success message

**Expected Results:**
- [ ] Save Entry button is enabled (blue)
- [ ] Success message: "2 row(s) saved successfully"
- [ ] Only valid rows saved to database
- [ ] Invalid row (Row 3) not saved
- [ ] Unsaved rows cleared after save
- [ ] New blank row appears

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-08: Save Entry - No Valid Rows**

**Steps:**
1. Add new blank row (don't fill data)
2. Click "Save Entry" button
3. Verify button is disabled (grey)

**Expected Results:**
- [ ] Save Entry button disabled (grey with 50% opacity)
- [ ] Button not clickable
- [ ] No save attempt occurs

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-09: Live Summary Display**

**Steps:**
1. Enter 2 valid rows with different treatments:
   - Row 1: 150x50x6 RHS, Qty=5, Length=4.0, Treatment=1 Coat
   - Row 2: 200UB25.4, Qty=3, Length=6.5, Treatment=Galv
2. Calculate both rows
3. Check Live Summary card (right sidebar)

**Expected Results:**
- [ ] "includes unsaved entry" indicator shows (yellow dot)
- [ ] Black Steel section shows aggregated Mass(T)
- [ ] ZP (T) shows Row 1 mass
- [ ] HDG (T) shows Row 2 mass (if Galv)
- [ ] Processed Steel section shows:
  - Material Cost (sum of both)
  - Fabrication Cost (sum)
  - Processing Cost (sum)
  - Surface Coating costs (per treatment)
  - Indirect Cost (sum)
- [ ] Grand Total = sum of all costs
- [ ] Sections are collapsible (click headers)
- [ ] Breakdown bar shows proportions

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-10: Saved Entries Display**

**Steps:**
1. After saving entries from TC-07
2. Scroll down to "Saved Entries" card
3. Check display of saved rows

**Expected Results:**
- [ ] Saved Entries card shows below calculator
- [ ] 2 saved rows visible (from TC-07)
- [ ] Each row shows: #, Member ID, Drg No, Section, Qty, Mass(T), Cost
- [ ] Rows are collapsed by default
- [ ] Cost shown in blue
- [ ] Delete and Expand buttons visible

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-11: Expand Saved Entry**

**Steps:**
1. Click on a saved row to expand
2. Verify calculated table appears
3. Check all 20 calculated columns

**Expected Results:**
- [ ] Row expands to show calculated table
- [ ] DataTable with 20 columns visible
- [ ] All values match original calculation
- [ ] Table is horizontally scrollable
- [ ] "Edit Entry" button appears

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-12: Edit Saved Entry**

**Steps:**
1. With saved row expanded, click "Edit Entry"
2. Verify input fields appear
3. Change Qty from original value
4. Click "Save Changes" (should validate)
5. If valid, verify save succeeds
6. Check calculated table updates

**Expected Results:**
- [ ] Edit Entry button shows input fields
- [ ] All 7 input fields editable (Member ID, Drg No, Section, Treatment, Qty, Length, Comments)
- [ ] Save Changes validates inputs
- [ ] Grey button if invalid, blue if valid
- [ ] Error message if invalid data
- [ ] Edit mode closes after save
- [ ] Calculated values update with new data
- [ ] Changes persist in database

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-13: Delete Saved Entry**

**Steps:**
1. Click delete button on a saved entry
2. Verify confirmation dialog appears
3. Click "Cancel" first
4. Click delete again
5. Click "Delete" to confirm

**Expected Results:**
- [ ] Delete button shows trash icon
- [ ] Confirmation dialog: "Are you sure you want to delete this entry?"
- [ ] "Cancel" closes dialog, entry remains
- [ ] "Delete" removes entry from list
- [ ] Entry removed from database
- [ ] Live Summary updates (doesn't include deleted entry)

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-14: Live Summary Excludes Saved Entries**

**Steps:**
1. Have some saved entries in database
2. Add new unsaved row with valid data
3. Calculate the unsaved row
4. Check Live Summary

**Expected Results:**
- [ ] Live Summary shows ONLY unsaved row data
- [ ] Saved entries NOT included in Grand Total
- [ ] "includes unsaved entry" indicator shows
- [ ] Grand Total updates only when unsaved rows change
- [ ] After saving, Grand Total resets to $0.00

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-15: Treatment Options**

**Test all treatment types:**
1. None (black steel)
2. 1 Coat (Zinc Primed)
3. 2 Coat (Paint)
4. 3 Coat (3PS)
5. Galv (Hot-dip galvanised)
6. Double Dip

**Steps:**
1. Create 6 rows with same section but different treatments
2. Calculate all rows
3. Compare Surface Coating costs

**Expected Results:**
- [ ] None: No coating cost
- [ ] 1 Coat: 750 × Mass(T)
- [ ] 2 Coat: 1200 × Mass(T)
- [ ] 3 Coat: 3600 × Mass(T)
- [ ] Galv: (Mass(T) × 1550) if Length ≤ 9.5, else (Mass(T) × 2325)
- [ ] Double Dip: Mass(T) × 2325
- [ ] Live Summary aggregates correctly by treatment type

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-16: Responsive Design**

**Steps:**
1. Test on desktop (wide screen)
2. Test on tablet (medium screen)
3. Test on mobile (narrow screen)

**Expected Results:**
- [ ] **Desktop**: Side-by-side layout (Calculator left, Summary right)
- [ ] **Tablet**: Side-by-side if >1120px, stacked if <1120px
- [ ] **Mobile**: Stacked layout (Summary top, Calculator middle, Saved bottom)
- [ ] All features work on all screen sizes
- [ ] Tables scroll horizontally on narrow screens
- [ ] Buttons remain clickable
- [ ] Text remains readable

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-17: Theme Mode (Light/Dark)**

**Steps:**
1. Switch to Light mode
2. Check all colors and contrast
3. Switch to Dark mode
4. Check all colors and contrast

**Expected Results:**
- [ ] **Light Mode**:
  - Pure white background (#FFFFFF)
  - Dark text on white
  - Tables have light grey headers
  - Blue accents visible
- [ ] **Dark Mode** (default):
  - Dark Navy Blue background (#1A2332)
  - Pure white text (#FFFFFF)
  - Dark tables with white text
  - Blue accents visible
- [ ] All text readable in both modes
- [ ] Summary section headers correct colors
- [ ] Calculate/Save buttons visible in both modes

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-18: Edge Cases**

**Test unusual inputs:**

1. **Very Large Qty**: 999999
2. **Very Small Length**: 0.01
3. **Decimal Qty**: 5.5
4. **Decimal Length**: 3.141592
5. **Very Long Member ID**: "MEMBER-ID-WITH-VERY-LONG-TEXT-123456789"

**Expected Results:**
- [ ] Large numbers calculate correctly
- [ ] Small decimals handle properly
- [ ] Decimal quantities accepted
- [ ] Long text truncates with ellipsis
- [ ] No overflow errors
- [ ] Currency formats correctly with commas
- [ ] Decimal places consistent

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-19: Error Handling**

**Test error scenarios:**

1. Invalid Section selection
2. Network disconnect during save
3. Corrupted data in database
4. Missing steel section data

**Expected Results:**
- [ ] Invalid section shows error
- [ ] Network errors show error SnackBar
- [ ] Corrupted data shows error state
- [ ] Missing data shows CHECK values
- [ ] Error messages are user-friendly
- [ ] App doesn't crash
- [ ] Retry options available

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

### **TC-20: Performance**

**Test with large datasets:**

1. Add 50 rows
2. Calculate all
3. Check Live Summary updates
4. Save entry
5. Load Saved Entries card

**Expected Results:**
- [ ] UI remains responsive with 50 rows
- [ ] Calculate operations complete quickly (<1s each)
- [ ] Live Summary updates smoothly
- [ ] Save operation completes in reasonable time (<3s)
- [ ] Saved entries load without delay
- [ ] Scroll performance is smooth
- [ ] No memory leaks or crashes

**Status:** ☐ Pass ☐ Fail  
**Notes:** _______________________________________________

---

## 📊 Test Summary

| Category | Total Tests | Passed | Failed | Notes |
|----------|-------------|--------|--------|-------|
| Project Selection | 1 | ___ | ___ | ___ |
| Rate Configuration | 1 | ___ | ___ | ___ |
| Validation | 3 | ___ | ___ | ___ |
| Calculations | 2 | ___ | ___ | ___ |
| Saving | 2 | ___ | ___ | ___ |
| Live Summary | 2 | ___ | ___ | ___ |
| Saved Entries | 4 | ___ | ___ | ___ |
| Treatments | 1 | ___ | ___ | ___ |
| Responsive | 1 | ___ | ___ | ___ |
| Themes | 1 | ___ | ___ | ___ |
| Edge Cases | 1 | ___ | ___ | ___ |
| Errors | 1 | ___ | ___ | ___ |
| Performance | 1 | ___ | ___ | ___ |
| **TOTAL** | **20** | ___ | ___ | ___ |

---

## 🐛 Bug Report Template

**Bug ID:** _______________  
**Test Case:** _______________  
**Severity:** ☐ Critical ☐ High ☐ Medium ☐ Low  
**Description:** _______________________________________________  
**Steps to Reproduce:**  
1. _______________  
2. _______________  
3. _______________  

**Expected:** _______________________________________________  
**Actual:** _______________________________________________  
**Screenshots:** _______________________________________________  
**Device/Browser:** _______________________________________________  
**Additional Notes:** _______________________________________________  

---

## ✅ Sign-Off

**Tester Name:** _______________________________________________  
**Date:** _______________________________________________  
**Version:** _______________________________________________  
**Overall Status:** ☐ PASS ☐ FAIL ☐ CONDITIONAL PASS  
**Comments:** _______________________________________________  
_______________________________________________  
_______________________________________________  

---

**Production Readiness:** ☐ READY ☐ NOT READY  
**Approval:** _______________________________________________

