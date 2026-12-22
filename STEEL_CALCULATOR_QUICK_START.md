# Steel Tonnage Calculator - Quick Start Guide

## 🚀 Getting Started

Welcome to the redesigned Steel Tonnage Calculator! This guide will help you get started quickly.

---

## 📋 What's New?

The calculator has been completely redesigned with:
- ✅ **Excel-style table format** for calculated values
- ✅ **Per-row Calculate button** (no more auto-calculate)
- ✅ **Project-specific rate configuration**
- ✅ **Input validation** to prevent errors
- ✅ **Edit functionality** for saved entries
- ✅ **Cleaner, more intuitive interface**

---

## 🎯 Basic Workflow

### Step 1: Select Your Project

1. Navigate to **Steel Tonnage Calculator**
2. Click the **Project dropdown**
3. Select your project from the list

> The calculator interface will appear once a project is selected.

---

### Step 2: Configure Project Rates (Optional)

Below the project selector, you'll see **"Project Calculation Rates"**:

**Default rates:**
- Weld Allowance: 1.5
- Processing Rate: 300 per tonne
- Total Hrs: 20 per tonne
- Indirect Cost: 450 per tonne

**To change rates:**
1. Click **"Edit Rates"**
2. Modify the values as needed
3. Click **"Save Rates"** (or "Reset to Defaults" to restore)

> These rates affect ALL calculations for this project.

---

### Step 3: Enter Steel Member Data

For each row, enter:

**Required fields** (validation enforced):
- **Section** - Select from dropdown (e.g., "150x50x6 RHS")
- **Qty** - Number of pieces (must be > 0)
- **Length** - Length in meters (must be > 0)

**Optional fields:**
- **Member ID** - Your reference ID
- **Drg No** - Drawing number
- **Treatment** - Surface treatment (None, 1 Coat, 2 Coat, 3 Coat, Galv, Double Dip)
- **Comments** - Any additional notes

> The Calculate button will turn **blue** when all required fields are filled, **grey** when missing data.

---

### Step 4: Calculate

1. Fill in the required fields (Section, Qty, Length)
2. Watch the **Calculate** button turn **blue**
3. Click **"Calculate"**
4. Review the **calculated values table** that appears

**Calculated columns (20 total):**
- Mat Type, S Length, Kg/m, Area/m, Mass(T), Surface Area
- Mass(T) Incl W, LM, Material Cost, Bolts, Processing
- Total Hrs, Fabrication, 1 Coat, 2 Coat, 3 Coat, Galv
- Indirect, Delivery Load, Cost

> All formulas use project-specific rates configured in Step 2.

---

### Step 5: Edit (Optional)

To modify a calculated row:

1. Click **"Edit"** button on the row
2. The calculated table disappears, fields become editable
3. Make your changes
4. Click **"Calculate"** again to recalculate

---

### Step 6: Add More Rows

1. Click **"Add Row"** button
2. Enter data for the new row
3. Calculate each row individually

> You can have multiple rows in various states (some calculated, some not).

---

### Step 7: Save Your Entry

1. Ensure at least one row has valid data and is calculated
2. Click **"Save Entry"** button
3. Success message shows how many rows were saved

> Only rows with valid data (Section, Qty > 0, Length > 0) are saved. Invalid rows are skipped automatically.

---

## 📊 Understanding the Live Summary

The **Live Summary** (right sidebar on desktop) shows:

### Sections:
1. **Black Steel** - Tonnage breakdown by treatment type
2. **Processed Steel** - Cost breakdown
3. **Installation** - Installation costs

### Key Features:
- 📊 **Grand Total** - Shows total cost (initially $0.00)
- 🟡 **"includes unsaved entry"** - Yellow indicator when viewing unsaved calculations
- 🔵 **Collapsible sections** - Click headers to expand/collapse
- 📈 **Breakdown bar** - Visual representation of cost distribution

> **Important**: Live Summary shows ONLY unsaved entries. Saved entries are displayed in the "Saved Entries" section below.

---

## 💾 Working with Saved Entries

### Viewing Saved Entries

Scroll down to the **"Saved Entries"** card:
- Each row shows: #, Member ID, Drg No, Section, Qty, Mass(T), Cost
- Click on a row to **expand** and see full calculated table
- Click again to **collapse**

### Editing Saved Entries

1. **Expand** the saved row (click on it)
2. Click **"Edit Entry"** button
3. Modify fields as needed
4. Click **"Save Changes"** (validation applies)
5. Calculated values update automatically

### Deleting Saved Entries

1. Click the **trash icon** on any saved row
2. Confirm deletion in the dialog
3. Entry is removed permanently

---

## ⚠️ Validation & Error Messages

### Calculate Button
- **Blue** = Ready to calculate (all required fields filled)
- **Grey** = Missing data (shows error if clicked)

### Save Entry Button
- **Blue** = At least one valid row exists
- **Grey** = No valid rows (button disabled)

### Error Messages
When you see a **yellow message**:
- Read the message carefully
- It tells you exactly what's missing
- Fill in the required fields
- Try again

---

## 🎨 Tips & Tricks

### 1. **Validation Colors**
- 🔵 Blue buttons = Action available
- ⚪ Grey buttons = Action unavailable or missing data
- 🟡 Yellow messages = Warnings/errors
- 🟢 Green messages = Success

### 2. **Keyboard Navigation**
- Tab between fields
- Enter to submit (in dropdowns)
- Shift+Tab to go back

### 3. **Efficient Data Entry**
- Fill Section first (it auto-populates Mat Type, Kg/m, Area/m from database)
- Use Tab key to move quickly between fields
- Calculate after completing each row
- Add all rows before saving (saves time)

### 4. **Treatment Selection**
- **None** = Black steel (no coating)
- **1 Coat** = Zinc Primed ($750/t)
- **2 Coat** = Paint 2 coats ($1,200/t)
- **3 Coat** = Paint 3 coats ($3,600/t)
- **Galv** = Hot-dip galvanised (rate varies by length)
- **Double Dip** = Double-dipped galvanising ($2,325/t)

### 5. **Cost Breakdown**
The **Cost** field includes:
- Material Cost
- Bolts
- Processing
- Fabrication
- Surface Treatment (based on selection)
- Indirect Costs

---

## 🔄 Typical Workflows

### Workflow A: Quick Single Entry
```
1. Select project
2. Enter Section, Qty, Length
3. Click Calculate
4. Review results
5. Click Save Entry
```

### Workflow B: Multiple Members
```
1. Select project
2. Configure project rates (if needed)
3. For each member:
   - Add Row
   - Enter data
   - Calculate
4. Review Live Summary
5. Click Save Entry once (saves all valid rows)
```

### Workflow C: Revise Existing Entry
```
1. Select project
2. Scroll to Saved Entries
3. Find and expand the entry
4. Click Edit Entry
5. Modify values
6. Click Save Changes
7. Review updated calculations
```

---

## ❓ Common Questions

**Q: Why is my Calculate button grey?**  
A: One or more required fields (Section, Qty, Length) is missing or invalid. Fill them in and the button will turn blue.

**Q: Can I save without calculating?**  
A: No, only calculated rows with valid data are saved.

**Q: What happens to invalid rows when I save?**  
A: They are automatically skipped. Only valid rows are saved to the database.

**Q: Why don't I see my saved entries in Live Summary?**  
A: Live Summary shows ONLY unsaved (current) entries. Saved entries appear in the "Saved Entries" section below.

**Q: Can I change project rates after calculating?**  
A: Yes, but you'll need to recalculate rows to apply the new rates.

**Q: What does "includes unsaved entry" mean?**  
A: It indicates the Live Summary is showing calculations for entries that haven't been saved yet.

**Q: How do I delete a row before saving?**  
A: Click the trash icon (🗑️) on the unsaved row.

**Q: Can I undo a save?**  
A: No, but you can delete saved entries using the delete button.

---

## 🐛 Troubleshooting

### Issue: Calculate button doesn't work
**Solution:** Check that Section, Qty, and Length are all filled with valid values (Qty > 0, Length > 0).

### Issue: Save Entry button is disabled
**Solution:** Make sure at least one row has been calculated with valid data.

### Issue: Calculations seem wrong
**Solution:** 
1. Check project rates in the configuration panel
2. Verify input data (Qty, Length)
3. Check treatment selection matches intended coating
4. Review steel section data

### Issue: Can't see calculated table
**Solution:** 
1. Make sure you clicked Calculate (not just filled fields)
2. If editing, click Calculate again after changes
3. Check browser console for errors

---

## 📞 Support

For issues not covered in this guide:
1. Review the technical documentation:
   - `STEEL_CALCULATOR_PROGRESS.md` - Implementation details
   - `VALIDATION_FEATURES.md` - Validation rules
   - `TESTING_CHECKLIST.md` - Test scenarios
2. Check the application logs
3. Contact the development team

---

## 🎓 Training Resources

**Recommended Learning Path:**
1. Read this Quick Start Guide (you're here! ✅)
2. Watch the demo video (if available)
3. Try the test scenarios from `TESTING_CHECKLIST.md`
4. Practice with sample project data
5. Review edge cases and validation rules

---

## 📝 Version Information

**Version:** 1.0  
**Last Updated:** December 2, 2026  
**Status:** Production Ready 🚀

**What's New in v1.0:**
- Complete UI redesign
- Excel-style table format
- Project-specific rate configuration
- Comprehensive input validation
- Enhanced edit functionality
- Improved Live Summary
- Better error messages

---

## ✅ Ready to Start?

1. ✅ Read this guide
2. ✅ Select your project
3. ✅ Configure rates (optional)
4. ✅ Enter your first steel member
5. ✅ Click Calculate
6. ✅ Review and Save

**You're all set! Happy calculating! 🎉**

