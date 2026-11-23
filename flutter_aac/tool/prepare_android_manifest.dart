import 'dart:io';

void main() {
  final sourceDirectory = Directory('android/app/src');
  if (!sourceDirectory.existsSync()) {
    stderr.writeln('Android scaffold missing. Run: flutter create . --platforms=android');
    exitCode = 1;
    return;
  }

  var processed = 0;
  for (final entity in sourceDirectory.listSync(recursive: true)) {
    if (entity is! File || entity.uri.pathSegments.last != 'AndroidManifest.xml') {
      continue;
    }

    var xml = entity.readAsStringSync();
    xml = xml.replaceAll(
      RegExp(r'\s*<uses-permission\s+android:name="android\.permission\.INTERNET"\s*/>'),
      '',
    );

    if (entity.path.contains('/main/')) {
      if (!xml.contains('android.permission.CAMERA')) {
        xml = xml.replaceFirst(
          '<application',
          '    <uses-permission android:name="android.permission.CAMERA" />\n\n    <application',
        );
      }

      // Android 11+ package visibility requires this query for installed TTS
      // engines. It does not grant network permission or initiate network calls.
      if (!xml.contains('android.intent.action.TTS_SERVICE')) {
        const queries = '''
    <queries>
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
    </queries>

''';
        xml = xml.replaceFirst('<application', '$queries    <application');
      }
    }

    entity.writeAsStringSync(xml);
    processed++;
  }

  if (processed == 0) {
    stderr.writeln('No AndroidManifest.xml files were found under android/app/src.');
    exitCode = 1;
    return;
  }

  // flutter create generates a counter-app widget test. This AAC app has its
  // own focused model and vocabulary colour tests instead.
  final generatedTest = File('test/widget_test.dart');
  if (generatedTest.existsSync()) {
    generatedTest.deleteSync();
  }

  stdout.writeln('Prepared $processed Android manifest(s): INTERNET removed; CAMERA and Android TTS query added.');
  stdout.writeln('Removed Flutter counter-app demo test.');
}
