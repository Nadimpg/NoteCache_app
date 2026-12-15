/// The in-app privacy policy. It must stay true: update it in the same
/// change as any feature that alters what the app stores or where data
/// goes, and bump [privacyPolicyUpdated].
library;

const privacyPolicyUpdated = '14 December 2026';

class PolicySection {
  const PolicySection(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

const privacyPolicySections = <PolicySection>[
  PolicySection('In short', [
    'StashNote does not collect, share or sell any personal data. There is '
        'no account, no advertising and no analytics, and the app has no '
        'permission to use the internet.',
  ]),
  PolicySection('What StashNote stores', [
    'The items, places, categories, reminders, photos and settings you add '
        'are saved only in StashNote’s private storage on this device. They '
        'are never sent to the developer or anyone else, and the developer '
        'cannot see them.',
  ]),
  PolicySection('Photos and camera', [
    'StashNote uses a photo only when you add one to an item. You choose it '
        'with Android’s photo picker or take it with the camera app, and '
        'StashNote receives just that photo. A copy is kept in the app’s '
        'private storage. StashNote does not browse or scan your photo '
        'library.',
  ]),
  PolicySection('Notifications', [
    'Reminders are scheduled on this device by Android. StashNote asks for '
        'permission to show notifications when you turn a reminder on. You '
        'can turn notifications off at any time in Android settings.',
  ]),
  PolicySection('Backups', [
    'A backup file is created only when you tap “Create backup”, and it is '
        'saved where you choose. StashNote never uploads it. If you choose a '
        'folder that belongs to a cloud storage app, that service’s own '
        'terms apply to the file.',
    'Backup files are not encrypted. Keep them somewhere safe, because '
        'anyone who has the file can read what is in it.',
    'Android’s automatic cloud backup is turned off for StashNote, so your '
        'data is not copied to your Google account. When you set up a new '
        'phone, Android may copy app data directly from your old phone; '
        'otherwise use a backup file.',
  ]),
  PolicySection('Deleting your data', [
    'Uninstalling StashNote, or clearing its storage in Android settings, '
        'permanently deletes everything it stored. Backup files you saved '
        'stay where you saved them until you delete them.',
  ]),
  PolicySection('Children', [
    'StashNote collects no data from anyone, including children.',
  ]),
  PolicySection('Changes to this policy', [
    'If this policy changes, the new version comes with the app update and '
        'the date at the top changes.',
  ]),
  PolicySection('Contact', [
    'For questions about this policy, use the developer contact details on '
        'StashNote’s Google Play listing.',
  ]),
];
