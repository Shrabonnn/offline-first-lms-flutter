import 'package:flutter/widgets.dart';

class AppSizes {
  AppSizes._();

  // =========================
  // Typography
  // =========================
  static const double display = 30;      // w600  login title
  static const double appBarTitle = 19;  // w600  app bar, empty-state title
  static const double sectionTitle = 17; // w600  section headings
  static const double buttonText = 15;   // w600  button, card title
  static const double body = 14;         // w400  body, row title (w600)
  static const double label = 13;        // w600  field label, chip, subtitle
  static const double small = 12;        // w400  meta, hint, error, badge
  static const double caption = 11;      // w500  nav label

  // =========================
  // Icons
  // =========================
  static const double icon = 20;
  static const double iconSmall = 16; // inside buttons, rows
  static const double iconNav = 22;

  // =========================
  // Padding
  // =========================
  static const double screenPadding = 18;
  static const double cardPadding = 14;
  static const double smallPadding = 8;

  static const EdgeInsets pagePadding =
  EdgeInsets.fromLTRB(screenPadding, 16, screenPadding, 24);
  static const EdgeInsets authPadding =
  EdgeInsets.fromLTRB(screenPadding, 68, screenPadding, 24);

  // =========================
  // Vertical Spacing
  // =========================
  static const double sectionGap = 22; // above a section heading
  static const double itemGap = 12;    // between fields, buttons, cards
  static const double smallGap = 6;    // title <-> subtitle, label <-> field

  // =========================
  // Border Radius
  // =========================
  static const double inputRadius = 12;
  static const double buttonRadius = 14;
  static const double cardRadius = 16;

  // =========================
  // Avatar
  // =========================
  static const double avatar = 42;      // list rows (radius 14)
  static const double avatarLarge = 64; // profile (radius 20)

  // =========================
  // Height
  // =========================
  static const double buttonHeight = 46;
  static const double fieldHeight = 46;

  // =========================
  // Screen size
  // =========================
  /// Shrinks big text on small phones, grows it on tablets.
  static double fit(BuildContext context, double size) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < 360) return size * 0.88;
    if (w >= 600) return size * 1.15;
    return size;
  }
}