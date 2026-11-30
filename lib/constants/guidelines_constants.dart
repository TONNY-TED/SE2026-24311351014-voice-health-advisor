// Guidelines constants: Malawi Standard Treatment Guidelines (6th ed, 2023).
// Single source of truth for the Guidelines feature citation / metadata strings.
// Keep these identical on the landing page, PDF viewer, Sources screen and README.

class GuidelinesConstants {
  // Source identity.
  static const String sourceId = 'MSTG-6th-2023';
  static const String title = 'Malawi Standard Treatment Guidelines';
  static const String edition = '6th';
  static const int editionYear = 2023;
  static const String publisher = 'Ministry of Health, Malawi';
  static const String place = 'Lilongwe';

  // Full citation (used on the landing page, viewer and Sources screen).
  static const String fullCitation =
      'Ministry of Health, Malawi. (2023). Malawi Standard Treatment Guidelines '
      '(6th ed.), incorporating the Malawi Essential Medicines List (MEML). '
      'Lilongwe: Ministry of Health.';

  // Short form citation.
  static const String shortCitation =
      'MoH, 2023, Malawi Standard Treatment Guidelines, sixth Edition.';

  // Bundled PDF asset (the file itself is never modified by the app).
  static const String pdfAssetPath = 'assets/guidelines/MSTG_6th_Edition_2023.pdf';
  static const String pdfFileName = 'MSTG_6th_Edition_2023.pdf';

  // Printed page count of the 6th edition.
  static const int printedPageCount = 559;

  // Landing page copy.
  static const String landingTitle =
      'Malawi Standard Treatment Guidelines (6th Edition, 2023)';
  static const String landingDescription =
      'These are the national clinical treatment guidelines issued by the '
      'Ministry of Health, Malawi. They cover the assessment and treatment of '
      'common conditions, medical emergencies, infectious diseases, maternal '
      'and child health, nutrition and other priority areas for health workers.';

  // Safety disclaimer (shown on the landing page and in the viewer).
  static const String disclaimer =
      'These are national treatment guidelines written for health workers. '
      'This app provides information only, not a diagnosis or prescription. '
      'See a qualified health worker, and in an emergency go to the nearest '
      'health facility.';

  // Permission / reproduction note.
  // TODO: leave empty until the exact permission wording is confirmed with the
  // Ministry of Health. The UI hides this section when it is empty.
  static const String guidelinesPermissionNote = '';

  // Notes shown on the Sources screen.
  static const String sourcesNotes =
      'Bundled offline PDF of the 6th edition (2023). Used for treatment '
      'guidance and reference only; it is not a diagnosis or prescription.';
}
