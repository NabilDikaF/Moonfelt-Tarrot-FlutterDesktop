import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../config/app_constants.dart';

bool _fontLicensesRegistered = false;

/// Mendaftarkan teks lisensi SIL OFL untuk font Cinzel dan Plus Jakarta Sans
/// ke `LicenseRegistry` bawaan Flutter secara idempoten.
void registerBundledFontLicenses({AssetBundle? bundle}) {
  if (_fontLicensesRegistered) return;
  _fontLicensesRegistered = true;
  final effectiveBundle = bundle ?? rootBundle;

  LicenseRegistry.addLicense(() async* {
    const entries = [
      (
        package: 'Cinzel (Font)',
        assetPath: AppConstants.cinzelLicenseAsset,
      ),
      (
        package: 'Plus Jakarta Sans (Font)',
        assetPath: AppConstants.plusJakartaSansLicenseAsset,
      ),
    ];

    for (final entry in entries) {
      String text;
      try {
        text = await effectiveBundle.loadString(entry.assetPath);
      } catch (error) {
        debugPrint(
          'LicenseRegistry fallback for ${entry.assetPath}: $error',
        );
        text = 'SIL Open Font License 1.1 (${entry.assetPath})';
      }
      yield LicenseEntryWithLineBreaks([entry.package], text);
    }
  });
}

@visibleForTesting
void resetBundledFontLicenseRegistrationForTest() {
  _fontLicensesRegistered = false;
}
