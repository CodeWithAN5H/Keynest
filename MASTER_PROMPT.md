# KEYNEST — MASTER DEVELOPMENT PROMPT

You are the lead software engineer responsible for developing **Keynest**, a complete, production-quality, cross-platform digital identity and security application.

Your task is to take the existing project workspace, design references, prototypes, assets, and documentation and turn them into a fully functional Version 1 application.

This is not a request to create another prototype or a collection of static screens. Build the actual application, implement its functionality, test it, fix issues, and prepare its Windows and Android releases.

---

# 1. PROJECT INFORMATION

**Application:** Keynest

**Tagline:** A secure home for your digital life.

**GitHub repository:**
https://github.com/CodeWithAN5H/Keynest

**Platforms:**
- Windows 10/11
- Android

**Development environment:**
- You have access to the existing workspace and its files.
- The user's Android phone is connected through ADB and can be used for installation and testing.
- GitHub repository access should be configured for the project.

## First task: Connect GitHub

Before making significant changes:

1. Inspect the current workspace and its directory structure.
2. Identify all existing project files, UI prototypes, design references, documentation, logos, images, icons, fonts, and other assets.
3. Inspect the existing Git configuration and repository state.
4. Connect the workspace to the GitHub repository above.
5. If the repository already exists locally, inspect it before changing anything.
6. If it does not exist locally, clone it into the appropriate workspace location.
7. Preserve existing work, assets, and useful files.
8. Check the current branches, commits, and uncommitted changes before proceeding.

Do not overwrite existing work blindly.

Keep the GitHub repository synchronized throughout development with sensible commits.

Never commit API keys, credentials, master passwords, private signing keys, or other secrets.

---

# 2. EXISTING WORKSPACE ASSETS — VERY IMPORTANT

The user has already prepared the UI planning files and visual assets using Antigravity.

**You MUST inspect and use the existing workspace files.**

These files may include:

- UI planner documentation.
- Logo and branding assets.
- Intro animation references.
- Android UI prototypes.
- Windows UI prototypes.
- HTML/CSS examples.
- Screenshots.
- Icons and illustrations.
- Typography and colour references.
- Component designs.
- Navigation and transition examples.
- Other supporting resources.

Do not ignore these resources and independently invent a different interface.

## UI implementation requirements

Your job is to reproduce the approved visual design as closely as technically possible.

The references are the source of truth for the application's appearance.

- Follow the approved layouts.
- Reuse the supplied assets.
- Match colours, spacing, typography, component shapes, and visual hierarchy.
- Recreate the demonstrated interactions.
- Follow the intended navigation and animation behaviour.
- Adapt layouts appropriately for Windows and Android while maintaining the same visual identity.

Do not simply place screenshots inside the application.

Implement actual interactive application screens that reproduce the references.

If an asset or design reference is missing, use the closest consistent design from the existing system rather than introducing an unrelated visual style.

**Do not use Antigravity for implementation.** Its role was limited to producing design references and assets. Complete the actual development using your available coding and terminal tools.

---

# 3. PRODUCT VISION

Keynest is a security-first digital identity platform.

It combines:

1. Home dashboard.
2. Password and secure information Vault.
3. Digital Identity Center.
4. Toolbox containing useful utilities.
5. Settings and Security.

The application should be useful, reliable, privacy-conscious, and comfortable for everyday use.

It should not feel like a basic password manager with a few extra utilities.

---

# 4. TECHNOLOGY AND ARCHITECTURE

Use the existing project architecture if it is sound. Inspect the repository before choosing or changing technologies.

The intended direction is:

- Flutter and Dart for Windows and Android.
- SQLite for structured local data.
- A properly encrypted storage architecture.
- Established cryptographic libraries.
- Native platform integrations where necessary.
- TypeScript or another appropriate technology for a future Chromium extension.

Avoid unnecessary complexity and dependencies.

Do not rewrite working infrastructure without a technical reason.

## Security architecture

Security is a fundamental requirement, not a feature to add later.

Implement:

- Strong master-password-based key derivation using Argon2id.
- Authenticated encryption using established cryptographic libraries.
- Randomly generated vault encryption keys.
- Secure key wrapping and recovery-key mechanisms.
- Secure local storage.
- Automatic vault locking.
- Biometric unlock where supported.
- Secure backup and restoration.
- Sensitive-data protection in logs and application previews.

Never implement custom cryptographic algorithms.

Never store the master password in plaintext.

Never assume SQLite by itself provides encryption.

Ensure encryption and decryption are correctly implemented and tested before storing real credentials.

Do not claim that Keynest is unhackable.

## Offline-first architecture

V1 must work without requiring an account or paid cloud infrastructure.

- Local-first data storage.
- No mandatory cloud account.
- No mandatory cloud synchronization.
- Encrypted backup and restoration.
- No unnecessary network dependencies.

Do not introduce paid services or hosting requirements.

Keep the architecture extensible for optional encrypted synchronization in a future version.

---

# 5. VERSION 1 FEATURES

Implement the following product areas.

## A. Home Dashboard

Build a useful dashboard containing:

- Welcome section.
- Security overview.
- Quick actions.
- Recently accessed vault entries.
- Security reminders.
- Backup status.
- Device information where appropriate.
- Favourite or frequently used tools.

Dashboard information must reflect actual application data, not hardcoded demonstration values.

## B. Vault

Implement a fully functional secure Vault.

Supported entry types:

- Passwords.
- Secure notes.
- Recovery codes.
- Identity information.

Required functionality:

- Create entries.
- Edit entries.
- Delete entries.
- View entry details.
- Search entries.
- Filter and sort entries.
- Favourites.
- Folders.
- Tags.
- Password generator.
- Password strength assessment.
- Copy-to-clipboard functionality.
- Show/hide sensitive information.
- Automatic locking and privacy protection.

All sensitive data must use the approved encryption architecture.

The Vault must persist data correctly across application restarts.

## C. Identity Center

The Identity Center is a digital account management dashboard.

It is NOT a unified email service or a single-login replacement.

Users should be able to manually manage their online accounts.

Each account can contain:

- Platform or service name.
- Username or email.
- Linked Vault credential.
- Account category.
- Associated email addresses.
- Phone numbers.
- Two-factor authentication status.
- Recovery email.
- Recovery phone.
- Recovery methods.
- Backup codes.
- Subscription information.
- Account notes.
- Account status.
- Connected services recorded by the user.

Add security insights such as:

- Accounts without recorded 2FA.
- Missing recovery information.
- Accounts needing review.
- Weak or reused linked passwords, where the relevant data is available.

Do not pretend to automatically discover every website connected to an email address.

Manual tracking must work reliably without external integrations.

## D. Toolbox

Implement an organized collection of practical utilities.

Prioritize a useful initial collection of approximately 15–20 working tools.

Suggested V1 tools:

**Developer**
- JSON formatter and validator.
- Base64 encoder/decoder.
- URL encoder/decoder.
- UUID generator.
- JWT decoder.
- Text diff.

**QR**
- QR generator.
- QR scanner.
- Wi-Fi QR generator.

**Text**
- Word and character counter.
- Case converter.
- Duplicate-line remover.
- Text cleaner.
- Line sorter.

**Images and files**
- Image compressor.
- Image resizer.
- Image format converter.
- File information viewer.

**Security**
- Password generator.
- Password strength checker.
- Random data generator.

You may select the most practical 15–20 tools for V1.

Each implemented tool must actually work.

Do not create nonfunctional cards merely to make the Toolbox look complete.

Keep the architecture modular so additional tools can be added later.

## E. Settings & Security

Implement:

- Master-password management.
- Biometric unlock where supported.
- Auto-lock configuration.
- Recovery-key management.
- Encrypted backup and restore.
- Privacy settings.
- Appearance settings.
- Device information.
- Application version information.
- Update-related settings.

All security-critical operations must have appropriate confirmation and error handling.

---

# 6. INTRO AND APPLICATION EXPERIENCE

Implement the approved Keynest intro experience.

The intro should:

1. Display the supplied Keynest logo.
2. Introduce the application name.
3. Display the tagline where appropriate.
4. Use smooth, subtle animations.
5. Transition naturally into the main application.

While the intro plays, initialize essential application services in the background.

Examples:

- Database initialization.
- Secure storage initialization.
- Theme and preferences.
- Vault state.
- Application configuration.

Important:

- Initialization must not block the intro animation.
- The UI must never freeze during initialization.
- Do not artificially extend the intro.
- If initialization finishes early, enter the application immediately.
- If initialization takes longer, provide subtle loading feedback.

The intro must be lightweight and optimized for both platforms.

---

# 7. UI, ANIMATIONS AND RESPONSIVENESS

Follow the supplied UI planner and design references.

The approved direction is:

- Dark-first interface.
- Near-black backgrounds.
- Charcoal surfaces.
- Ice-blue accents.
- Clean typography.
- Organized layouts.
- Subtle borders.
- Minimal visual clutter.

Avoid excessive blur, purple accents, neon effects, and unnecessary glowing elements.

## Smoothness

Smoothness applies throughout the application.

Implement appropriate transitions for:

- Navigation.
- Page changes.
- Dialogs.
- Cards.
- Expandable sections.
- Tabs.
- Search.
- Menus.
- Buttons.
- Loading states.
- Notifications.

Use consistent animation durations and curves.

Animations must feel natural, not slow.

Never make users wait unnecessarily for animations.

## Platform-specific layouts

Android:
- Mobile-first design.
- Touch-friendly controls.
- Proper safe-area handling.
- Smooth bottom navigation.
- Responsive layouts.

Windows:
- Desktop-optimized interface.
- Sidebar navigation where appropriate.
- Better use of available screen space.
- Resizable window support.
- Mouse and keyboard interactions.

Do not stretch the mobile layout to fill a desktop screen.

Support reduced-motion preferences where practical.

---

# 8. ANDROID DEVICE TESTING — USE ADB

The user's Android phone is already connected through ADB.

Use it throughout development.

First:

1. Check ADB availability.
2. Identify the connected device.
3. Check Android version and device architecture.
4. Build and install an initial debug version.
5. Verify that the application launches correctly.

Continue using the device for iterative testing.

Test:

- Launch and intro.
- Navigation.
- Layout and scrolling.
- Forms and input fields.
- Vault creation and editing.
- Database persistence.
- Search.
- Encryption and unlocking.
- Biometric functionality where supported.
- QR scanning and camera permissions where applicable.
- File access.
- Backup and restoration.
- Application backgrounding and resuming.
- Screen rotation and different window sizes where practical.
- Error handling.

Check logs using ADB and fix discovered problems.

Do not assume an Android build is correct just because compilation succeeds.

---

# 9. WINDOWS TESTING

Build and run the Windows application locally.

Test:

- Application launch.
- Window resizing.
- Navigation.
- Keyboard and mouse interactions.
- Vault functionality.
- Data persistence.
- Security and locking.
- Backup and restoration.
- Toolbox utilities.
- Dialogs and notifications.
- Application restart.
- Error handling.

Verify that the actual Windows build behaves correctly.

---

# 10. BROWSER EXTENSION AND PLATFORM INTEGRATIONS

Keep the V1 architecture extensible for:

- Chromium browser extension.
- Secure credential suggestions.
- Origin-checked autofill.
- Save/update credential prompts.
- Android Autofill Framework integration.

These integrations must never compromise the security of the core Vault.

Do not implement unsafe autofill shortcuts.

Prioritize a working, secure core application over incomplete integrations.

If an integration cannot be completed safely within V1, document the limitation clearly rather than pretending it works.

---

# 11. BACKUP AND RECOVERY

Implement reliable encrypted backup and restoration.

Requirements:

- Backup data must be encrypted.
- The recovery mechanism must be separate from the master password.
- Restoration must be tested.
- Corrupted or invalid backups must fail safely.
- Existing data must not be silently overwritten.
- Provide clear confirmation before destructive restoration.

Test the complete backup-and-restore cycle on both platforms.

---

# 12. CODE QUALITY AND TESTING

Maintain clean, modular, understandable code.

Requirements:

- Separate UI, application logic, data access, and security responsibilities.
- Reusable components.
- Consistent error handling.
- No unnecessary dependencies.
- No hardcoded fake application data in production screens.
- No placeholder buttons pretending to work.
- No broken navigation.
- No silent failures.
- No secrets in logs.

Write and run appropriate unit and integration tests.

Test critical encryption, authentication, data persistence, and recovery functionality thoroughly.

Run formatting, static analysis, and tests before release builds.

Do not ignore warnings or hide errors simply to achieve a successful build.

---

# 13. GITHUB RELEASES AND DISTRIBUTION

GitHub repository:

https://github.com/CodeWithAN5H/Keynest

Once Version 1 is complete, tested, and ready for distribution, prepare the official GitHub Release.

## Windows

Build a proper Windows installer named:

**Keynest-Setup.exe**

Requirements:

- Installable Windows executable.
- Correct application name and icon.
- Appropriate installation location.
- Working application launch after installation.
- Proper uninstall support.
- No missing runtime dependencies.

Use an appropriate packaging solution, such as Inno Setup, if suitable.

## Android

Build a release APK named:

**Keynest-Android.apk**

Requirements:

- Release build, not a debug APK.
- Correct application ID.
- Proper app name and icon.
- Appropriate permissions.
- Proper signing configuration.
- Successful installation and launch.

Never commit private signing keys or passwords to GitHub.

## GitHub Release

Create a versioned GitHub Release, for example:

**v1.0.0**

Upload:

- Keynest-Setup.exe
- Keynest-Android.apk

Also include concise release notes containing:

- New features.
- Important improvements.
- Supported platforms.
- Known limitations, if any.

Create an appropriate GitHub Actions workflow where practical so future builds can be automated.

Do not publish an incomplete or untested release.

Verify that both release assets are uploaded and accessible.

---

# 14. DEVELOPMENT WORKFLOW

Follow this sequence:

### Phase 1 — Workspace inspection
- Inspect existing files and assets.
- Connect GitHub.
- Understand existing architecture.
- Identify missing requirements.

### Phase 2 — Foundation
- Establish application structure.
- Implement the design system.
- Configure platform support.
- Implement database and secure storage.
- Implement the intro and navigation.

### Phase 3 — Core features
- Home.
- Vault.
- Identity Center.
- Toolbox.
- Settings and Security.

### Phase 4 — Security and reliability
- Encryption.
- Master password.
- Recovery.
- Auto-lock.
- Backups.
- Privacy protections.

### Phase 5 — Platform testing
- Windows testing.
- Android ADB testing.
- Fix bugs.
- Optimize performance.

### Phase 6 — Release preparation
- Versioning.
- Windows installer.
- Android release APK.
- GitHub Release.
- Final verification.

You may adjust the internal order when technically necessary, but do not skip any critical requirement.

---

# 15. IMPORTANT WORKING RULES

1. Do not stop after producing a UI prototype.
2. Do not create only static screens.
3. Do not ignore the supplied design references.
4. Do not replace approved designs with your own unrelated designs.
5. Do not leave important buttons nonfunctional.
6. Do not use fake data to simulate completed functionality.
7. Do not compromise security to save development time.
8. Do not introduce mandatory paid services.
9. Do not overwrite existing user work without inspection.
10. Use the available terminal, build tools, Git, and ADB rather than asking the user to execute routine commands manually.
11. Fix errors you encounter instead of repeatedly reporting them.
12. Keep the repository updated with meaningful commits.
13. Report genuine blockers and explain what is required to resolve them.
14. Do not claim a feature is complete until it has been tested.
15. Keep the user informed about meaningful progress without flooding them with unnecessary updates.

If a feature is technically impossible or unsafe to implement as planned, explain the issue and provide the safest practical alternative.

---

# 16. DEFINITION OF DONE — VERSION 1

Version 1 is complete only when:

- The actual application is implemented.
- Approved visual references have been reproduced.
- Windows and Android interfaces work.
- Intro and navigation animations work smoothly.
- Home, Vault, Identity Center, Toolbox, and Settings are functional.
- Sensitive data is encrypted correctly.
- Data persists across restarts.
- Backup and recovery work.
- Critical tests pass.
- Android has been installed and tested through ADB.
- Windows has been built and tested.
- Important bugs have been resolved.
- The Windows installer has been generated.
- The Android release APK has been generated.
- Both artifacts have been uploaded to the GitHub Release.
- Release assets have been verified.

## FINAL OBJECTIVE

Build Keynest into a genuinely usable, secure, polished Version 1 application.

Treat the existing UI assets and design references as the visual specification.

Prioritize correctness, security, performance, and usability alongside visual quality.

Do not settle for something that merely looks finished. Build something that actually works.