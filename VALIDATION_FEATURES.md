# Input Validation Features - Steel Calculator

## Overview

Comprehensive input validation has been added to the Steel Tonnage Calculator to prevent errors and improve user experience. Users receive clear feedback when required fields are missing or invalid.

---

## ✅ Validation Rules

### Required Fields
For all calculator rows (both unsaved and saved entries):

1. **Section** - Must be selected from dropdown
2. **Qty** - Must be filled and > 0
3. **Unit Length** - Must be filled and > 0

### Optional Fields
- Member ID
- Drg No
- Treatment (defaults to "None")
- Comments

---

## 🎯 Validation Implementation

### 1. Calculate Button (Unsaved Rows)

**Location**: `SteelTableRow` widget

**Behavior**:
- Button shows in **grey** when validation fails
- Button shows in **blue** when validation passes
- Always clickable, but shows error message when invalid
- Validation resets when user edits any field

**Visual Feedback**:
```
✅ Valid State:
   - Blue background (#1C75BC)
   - White text
   - Calculate icon visible

❌ Invalid State:
   - Grey background (#64748B)
   - White text (semi-transparent)
   - Calculate icon visible
```

**Error Message** (when clicked while invalid):
```
"Please fill in Section, Qty (>0), and Length (>0) before calculating"
```
- Shown as yellow SnackBar (warning color)
- Floating behavior
- 3-second duration

**Code Location**: 
- `lib/features/steel/presentation/widgets/steel_table_row.dart`
- Methods: `_canCalculate()`, `_handleCalculate()`

---

### 2. Save Entry Button (Main Calculator)

**Location**: `SteelCalculatorWidget`

**Behavior**:
- Disabled (greyed out) when no valid rows exist
- Enabled (blue) when at least one valid row exists
- Only saves rows that pass validation
- Shows count of saved rows in success message

**Visual Feedback**:
```
✅ Enabled State:
   - Blue background (#1C75BC)
   - White text
   - Save icon visible
   - Clickable

❌ Disabled State:
   - Grey background (30% opacity)
   - White text (50% opacity)
   - Save icon visible
   - Not clickable
```

**Validation Logic**:
- Filters out invalid rows before saving
- Only saves rows with Section, Qty > 0, Length > 0
- Shows warning if no valid rows exist

**Success Message**:
```
"X row(s) saved successfully"
```
- X = number of valid rows saved
- Green SnackBar (success color)

**Error Message** (if no valid rows):
```
"Please add at least one valid row before saving 
(Section, Qty > 0, Length > 0 required)"
```
- Yellow SnackBar (warning color)
- Floating behavior
- 4-second duration

**Code Location**:
- `lib/features/steel/presentation/widgets/steel_calculator_widget.dart`
- Methods: `_hasValidRows()`, `_onSaveEntry()`

---

### 3. Save Changes Button (Saved Entries Edit Mode)

**Location**: `SavedSteelRow` widget

**Behavior**:
- Changes color based on validation state
- Always clickable, but shows error when invalid
- Validation checks happen when button clicked
- Prevents saving invalid data

**Visual Feedback**:
```
✅ Valid State:
   - Blue background (#1C75BC)
   - White text
   - Save icon visible

❌ Invalid State:
   - Grey background (#64748B)
   - White text
   - Save icon visible
```

**Error Message** (when clicked while invalid):
```
"Please fill in Section, Qty (>0), and Length (>0)"
```
- Yellow SnackBar (warning color)
- Floating behavior
- 3-second duration

**Code Location**:
- `lib/features/steel/presentation/widgets/saved_steel_row.dart`
- Methods: `_canSaveChanges()`, save button onPressed

---

## 📊 Validation Flow Diagram

```
User enters data
       ↓
Field validation checks
       ↓
   Valid? ━━━ Yes → Button turns BLUE ✅
       ↓
       No
       ↓
  Button turns GREY ⚠️
       ↓
 User clicks button
       ↓
   Valid? ━━━ Yes → Perform action ✅
       ↓
       No
       ↓
 Show error message ❌
(Yellow SnackBar)
```

---

## 🎨 Color Scheme

| State | Color | Hex | Purpose |
|-------|-------|-----|---------|
| Valid/Enabled | Primary Blue | #1C75BC | Action available |
| Invalid/Disabled | Text Secondary | #64748B | Action unavailable |
| Warning Message | Warning Yellow | #F59E0B | Error feedback |
| Success Message | Success Green | #00C875 | Success feedback |
| Error Message | Danger Red | #E8412C | Error feedback |

---

## 🔧 Technical Implementation

### Validation Function Template

```dart
bool _canPerformAction() {
  final section = widget.row.inputs[SteelRow.steelSection] ?? '';
  final qty = widget.row.inputs[SteelRow.qty] ?? '';
  final length = widget.row.inputs[SteelRow.unitLength] ?? '';
  
  return section.isNotEmpty && 
         qty.isNotEmpty && 
         length.isNotEmpty &&
         (double.tryParse(qty) ?? 0) > 0 &&
         (double.tryParse(length) ?? 0) > 0;
}
```

### Button Style Template

```dart
ElevatedButton.icon(
  onPressed: _handleAction,
  icon: Icon(Icons.action_icon, size: 16),
  label: Text('Action'),
  style: ElevatedButton.styleFrom(
    backgroundColor: _canPerformAction() 
        ? AppColors.primaryBlue 
        : AppColors.textSecondary,
    foregroundColor: Colors.white,
  ),
)
```

### Error Message Template

```dart
ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(
    content: Text('Error message here'),
    backgroundColor: AppColors.warning,
    behavior: SnackBarBehavior.floating,
    duration: Duration(seconds: 3),
  ),
);
```

---

## 🧪 Test Scenarios

### Scenario 1: Calculate with Missing Section
1. Leave Section empty
2. Fill Qty = 5
3. Fill Length = 3.5
4. Click Calculate
5. **Expected**: Grey button, error message shown

### Scenario 2: Calculate with Zero Qty
1. Select Section = "150x50x6 RHS"
2. Fill Qty = 0
3. Fill Length = 3.5
4. Click Calculate
5. **Expected**: Grey button, error message shown

### Scenario 3: Calculate with Valid Data
1. Select Section = "150x50x6 RHS"
2. Fill Qty = 5
3. Fill Length = 3.5
4. Click Calculate
5. **Expected**: Blue button, calculation succeeds, table shows

### Scenario 4: Save Entry with No Valid Rows
1. Add blank row (no data)
2. Click Save Entry
3. **Expected**: Button disabled (grey)

### Scenario 5: Save Entry with Mixed Rows
1. Row 1: Valid (Section + Qty + Length filled)
2. Row 2: Invalid (Section missing)
3. Click Save Entry
4. **Expected**: Only Row 1 saved, success message shows "1 row(s) saved"

### Scenario 6: Edit Saved Entry with Invalid Data
1. Expand saved entry
2. Click Edit Entry
3. Clear Section field
4. Click Save Changes
5. **Expected**: Grey button, error message shown

---

## 📈 User Experience Benefits

1. **Clear Visual Feedback**: Users immediately know if data is valid
2. **Prevent Errors**: Can't save invalid data to database
3. **Helpful Messages**: Clear instructions on what's needed
4. **Non-Blocking**: Users can still interact with invalid rows
5. **Incremental Validation**: Validation updates as user types
6. **Consistent UX**: Same validation across all calculator areas

---

## 🚀 Future Enhancements

Potential improvements to consider:

1. **Real-time Field Validation**
   - Red border on invalid fields as user types
   - Inline error messages below fields
   - Green checkmark on valid fields

2. **Validation Summary**
   - Show count of valid vs invalid rows
   - "Fix All" button to highlight issues
   - Validation status indicator per row

3. **Advanced Validation**
   - Min/Max value constraints
   - Decimal place restrictions
   - Custom validation rules per project

4. **Accessibility**
   - Screen reader announcements for validation errors
   - Keyboard navigation to invalid fields
   - ARIA labels on validation states

---

## 📝 Notes

- Validation is performed client-side only (no server-side validation yet)
- Empty rows are automatically filtered out in Live Summary
- Validation doesn't prevent row deletion
- Comments field is never validated (always optional)
- Treatment field defaults to empty string (valid)

---

**Last Updated**: December 2, 2026  
**Version**: 1.0  
**Status**: Production Ready ✅
