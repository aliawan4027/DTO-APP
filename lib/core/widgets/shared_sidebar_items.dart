import 'package:flutter/material.dart';
import 'sidebar_nav.dart';

const List<SidebarItem> appSidebarItems = [
  SidebarItem(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: '/dashboard',
  ),
  SidebarItem(
    label: 'Create Project',
    icon: Icons.add_box_outlined,
    route: '/create-project',
  ),
  SidebarItem(
    label: 'Project Details',
    icon: Icons.folder_open_outlined,
    route: '/projects',
  ),
  SidebarItem(
    label: 'Steel Tonnage',
    icon: Icons.straighten_outlined,
    route: '/steel',
  ),
  SidebarItem(
    label: 'Purlins',
    icon: Icons.view_column_outlined,
    route: '/purlins',
  ),
  SidebarItem(
    label: 'Additional Items',
    icon: Icons.add_circle_outline,
    route: '/additional-items',
  ),
  SidebarItem(
    label: 'Extra Costs',
    icon: Icons.attach_money,
    route: '/extra-costs',
  ),
  SidebarItem(
    label: 'Project Cost Summary',
    icon: Icons.summarize_outlined,
    route: '/project-cost-summary',
  ),
  SidebarItem(label: 'History Log', icon: Icons.history, route: '/history-log'),
  SidebarItem(
    label: 'Export Excel',
    icon: Icons.table_chart_outlined,
    route: '/export-excel',
  ),
  SidebarItem(
    label: 'Export PDF',
    icon: Icons.picture_as_pdf_outlined,
    route: '/export-pdf',
  ),
  SidebarItem(
    label: 'Settings',
    icon: Icons.settings_outlined,
    route: '/settings',
  ),
  SidebarItem(
    label: 'PMS',
    icon: Icons.manage_accounts_outlined,
    route: '/pms',
  ),
];
