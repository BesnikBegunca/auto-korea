// Përshtat dosjen iOS që e krijon `flutter create`. Mund të ekzekutohet disa herë pa dëm.
import 'dart:io';

void edit(String path, String Function(String) fn) {
  final f = File(path);
  if (!f.existsSync()) return stdout.writeln('U kapërcye: $path');
  final before = f.readAsStringSync(), after = fn(before);
  if (after != before) f.writeAsStringSync(after);
  stdout.writeln('Gati: $path');
}

void main() {
  edit('ios/Runner/Info.plist', (s) {
    const keys = '''
	<key>ITSAppUsesNonExemptEncryption</key>
	<false/>
	<key>NSSupportsLiveActivities</key>
	<true/>
	<key>LSApplicationQueriesSchemes</key>
	<array>
		<string>https</string>
		<string>tel</string>
	</array>
''';
    if (!s.contains('ITSAppUsesNonExemptEncryption')) {
      final i = s.lastIndexOf('</dict>');
      s = s.substring(0, i) + keys + s.substring(i);
    }
    return s
        .replaceFirst(RegExp(r'<key>UISupportedInterfaceOrientations</key>\s*<array>.*?</array>', dotAll: true), '<key>UISupportedInterfaceOrientations</key>\n\t<array>\n\t\t<string>UIInterfaceOrientationPortrait</string>\n\t</array>')
        .replaceFirst(RegExp(r'<key>CFBundleDisplayName</key>\s*<string>[^<]*</string>'), '<key>CFBundleDisplayName</key>\n\t<string>Auto Korea</string>')
        .replaceFirst(RegExp(r'<key>CFBundleDevelopmentRegion</key>\s*<string>[^<]*</string>'), '<key>CFBundleDevelopmentRegion</key>\n\t<string>sq</string>');
  });
  // Njoftimet: kodi ynë në vend të atij të gatshmit.
  if (Directory('ios').existsSync()) File('tool/iphone/AppDelegate.swift').copySync('ios/Runner/AppDelegate.swift');
  // Dritarja në Windows.
  edit('windows/runner/main.cpp', (s) => s.replaceFirst(RegExp(r'window\.Create\(L"[^"]*"'), 'window.Create(L"Auto Korea"').replaceFirst(RegExp(r'Win32Window::Size size\(\d+, \d+\)'), 'Win32Window::Size size(1360, 860)'));
  // Vetëm iPhone.
  edit('ios/Runner.xcodeproj/project.pbxproj', (s) => s.replaceAll('TARGETED_DEVICE_FAMILY = "1,2";', 'TARGETED_DEVICE_FAMILY = 1;'));
}
