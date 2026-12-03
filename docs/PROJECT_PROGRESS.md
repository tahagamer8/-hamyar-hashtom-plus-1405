# Fahmino - Project Progress

This file is the recovery point for the work on branch `feature/exam-sections-2a`.
Read it first when resuming. It is updated after every batch.

## 0. EXACT NEXT ACTION (read this first)

**Open a DRAFT pull request from `feature/exam-sections-2a` into `main`, for CI
validation only. It must never be merged.**

- Status of permission: **PENDING.** The owner has not yet answered. Rule in
  force: no pull request without the owner's explicit permission. Do not open it
  until the owner says yes.
- Why a pull request: it is the only way the available tools can start the
  workflow (it runs on pull requests) AND read the results (check runs of a pull
  request). Pushes to this branch trigger nothing, and no tool can dispatch a
  workflow or read run logs.
- After it is open: read the check runs, fix every root cause (compile error,
  analyzer warning, test failure, dependency or asset-generation problem), commit,
  re-read the checks, and record the real results in section 2 of this file.
- If the owner declines: continue with Batch C (content audit) and keep every code
  change labelled unverified.

## 1. Where things stand

| Item | Value |
| --- | --- |
| Repository | `tahagamer8/-hamyar-hashtom-plus-1405` |
| Working branch | `feature/exam-sections-2a` |
| Base (`main`, never modified) | `518db98` (its message says "Verified by CI run 809") |
| Last code commit | `e090ff8` |
| Previous progress-record commit | `3c48036` |
| Checkpoint recorded here | usage-limit checkpoint, after Batch A |
| Working tree | Clean. All work is pushed directly to the branch through the API; there is no local checkout and nothing is uncommitted. |
| Open pull requests for this branch | None |

Rules in force: never modify or merge into `main`; no pull request without the
owner's permission; never run `extract.yml`; no secrets in code; nothing is
called verified unless a test or build actually succeeded.

## 2. Verification status (read this before trusting anything)

**No test, analysis or build has been executed for any commit on this branch.**
Everything below is "implemented, unverified". No APK has been built from this
branch.

Why nothing could be executed:

- The authoring environment has no Flutter or Dart toolchain and no network, so
  `dart format`, `flutter analyze`, `flutter test` and `flutter build apk` cannot
  run there.
- The available GitHub tools cannot dispatch a workflow or read workflow runs or
  logs. The only readable CI result is the check runs of a pull request, and a PR
  needs the owner's permission.
- `.github/workflows/build_apk.yml` runs only on pushes to `main`, on any pull
  request, and on manual dispatch. Pushing to this branch starts nothing.
- The access token used for pushes lacks permission to change workflow files
  (a push that touched `build_apk.yml` was refused with HTTP 403).

What a review by reading did find and fix (all still unverified by a compiler):

- `test/ai_chat_states_test.dart` lacked imports of `dart:convert` and
  `dart:typed_data` (compile error) - fixed in `733227c`.
- `pdf_repository.dart` had an unused `dart:async` import (analyzer warning that
  fails `flutter analyze`) and a partial `foundation` import - fixed in `733227c`.
- `LearningPdfsCard` would have overflowed in an existing test that places it in a
  non-scrolling `Scaffold` - fixed in `4e84156`.
- Mixed exam title repeated the word "exam" - fixed in `04edf3c`.
- Delete-all of saved PDFs left partial files of interrupted saves - fixed in `e090ff8`.

What the workflow can do once it runs (read from the file, not observed):
Vazirmatn download, PDF generator unit tests, generation of exactly 70 PDFs,
`flutter pub get`, `flutter analyze --no-fatal-infos`, `flutter test`,
`flutter build apk --release --split-per-abi`, and an applicationId/version check.
It does **not** check that the PDFs are inside the finished APK.

## 3. Commit log of this branch (oldest first)

| SHA | What |
| --- | --- |
| `ac20776` | Batch 2a: exam section routes, hubs, home card |
| `4a06c24` | Batch 2b: real MCQ practice flow and interactive exam hub (8 files modified, 13 added) |
| `373c837` | tests: keep the question grid on screen |
| `04edf3c` | fix: mixed exam title |
| `019ebcc` | Batch 3a: design tokens, theme, subject styles (Art and English workbook icons) |
| `24dc9b6` | Batch 3b: subjects-first home screen |
| `e3a32e3` | removed unused `home_subjects_list.dart` |
| `52a9578` | Batch 3c: other screens (subject cards, subject page, favorites, settings, retry view) |
| `b527151` | content library: honest step-by-step wording, retry, chapter progress |
| `c964d45` | study guide states, PDF reader error handling, home step-by-step wording |
| `1abea61` | PDF storage, progress, offline reading, PDF library |
| `cf06f28` | PDF tests |
| `4e84156` | fix: combined PDF card overflow |
| `733227c` | fix: compile and analyze errors found by review |
| `069b1f6` | test: 70 PDFs in the asset bundle; `tooling/verify_apk_pdfs.py` |
| `e090ff8` | fix: delete-all clears interrupted-save leftovers |
| `3c48036` | docs: first version of this file |

## 4. Completed tasks (implemented, unverified)

- **Exam sections**: MCQ hub with four levels (Easy and SAMPAD disabled with a
  "به‌زودی" badge; Intermediate/Advanced open only when real questions exist),
  subject picker, 10-question practice with navigation, scoring, review, retry,
  leave confirmation and saved attempts. Interactive exam hub (mixed exam + one
  per subject) on top of the existing `TimedCombinedExamScreen`, which gained a
  leave confirmation, a wall-clock-aware timer and a time-out notice.
- **Design system**: `AppSpace`/`AppRadius`, `IconBadge`, consistent theme
  (buttons, chips, bottom sheet), `ErrorRetryView`, text-scale-aware tiles.
- **Home**: all 13 subjects first, then quick access, exams, tools, PDF library.
- **Screens restyled**: subjects, feature chooser, subject page (MCQ entries,
  videos labelled "coming soon"), favorites, settings (privacy card), content
  library (retry, progress, honest step-by-step note), study guide (loading,
  failure + retry, generic requests, suggestion chips), PDF reader.
- **PDF system**: repository with atomic saves, progress, duplicate and
  concurrent-save handling, truncated-file detection, disk-full mapping, offline
  reading of saved copies, PDF library screen at `/pdf-library`.

## 5. Files

Added (main code): `lib/core/theme/app_tokens.dart`, `lib/core/widgets/icon_badge.dart`,
`lib/core/widgets/error_retry_view.dart`, `lib/features/quiz/domain/{mcq_question,subject_pack}.dart`,
`lib/features/quiz/data/{subject_pack_repository,mcq_history_store}.dart`,
`lib/features/quiz/presentation/{providers/quiz_providers,widgets/quiz_status_views}.dart`,
`lib/features/quiz/presentation/screens/{mcq_subject_picker_screen,mcq_practice_screen,interactive_exam_screen}.dart`,
`lib/features/subjects/presentation/widgets/subject_tile.dart`,
`lib/features/home/presentation/widgets/{exam_sections_card,home_subjects_grid,home_tools_row}.dart`,
`lib/features/documents/{domain/{pdf_document_ref,pdf_size,pdf_strings},data/pdf_repository,presentation/{controllers/pdf_document_controller,providers/pdf_providers,widgets/pdf_document_tile,screens/pdf_library_screen}}.dart`,
`tooling/verify_apk_pdfs.py`.

Modified (main code): `mcq_level.dart`, `mcq_tests_home_screen.dart`,
`interactive_exams_home_screen.dart`, `timed_combined_exam_screen.dart`,
`app_routes.dart`, `app_router.dart`, `app_colors.dart`, `app_theme.dart`,
`subject_style.dart`, `subject_card.dart`, `subjects_screen.dart`,
`feature_subjects_screen.dart`, `subject_detail_screen.dart`, `favorites_screen.dart`,
`settings_screen.dart`, `home_screen.dart`, `home_feature_grid.dart`,
`content_library_screen.dart`, `ai_chat_screen.dart`, `pdf_reader_screen.dart`,
`learning_pdfs_card.dart`, `subject_pdf_card.dart`.

Removed: `home_subjects_list.dart` (replaced by `home_subjects_grid.dart`).

Added tests: `test/{mcq_question_selection,mcq_practice_screen,interactive_exams,home_screen_layout,subject_screens,design_system,ai_chat_states,pdf_repository,pdf_stale_part,pdf_document_controller,pdf_document_tile,pdf_library_screen,pdf_document_ref,learning_pdfs_card,generated_pdfs_bundle}_test.dart`,
`test/helpers/{quiz_fixtures,fake_pdf_repository,pdf_test_env}.dart`.
Rewritten: `test/exam_sections_navigation_test.dart`. Existing tests were not edited.

## 5a. Facts established by inspection

- `assets/generated_pdfs/` holds only `.gitkeep`; the 70 PDFs (13 subjects x 5 +
  5 combined) are generated by the CI build and bundled through the declared
  asset folder. A source checkout has none.
- `assets/fonts/Vazirmatn/` holds only `.gitkeep`; CI downloads the four fonts.
- The study guide is on-device by design: `worker/README.md` records that
  `POST /api/chat` returns 410 because Gemini's terms bar under-18 use. No
  external AI is wired and none should be added.
- "گام‌به‌گام" is one worked example plus suggested steps per chapter, not the
  textbook answer key. Its wording now says so.
- Every PDF is a bundled asset and opens offline. "Download" means saving a copy
  into app storage. There is no PDF server, and none was invented.
- 13 subject packs exist: arabic, art, english, english_workbook, math, persian,
  quran, religion, science, social, thinking, work, writing.
- Art pack read in full: 5 chapters, contiguous page ranges (the last chapter has
  no `pageEnd`), 15 standard questions and 5 `advancedQuestions` (one per chapter).
  Every advanced question is a template ("for question X, answer Y was chosen;
  which reasoning explains it?") with distractors borrowed from other chapters, so
  the "Advanced" level is easier than its name suggests. It is labelled
  "authored reasoning questions".

## 6. Known bugs and unresolved issues

1. **CI never ran on this branch.** Compile errors, analyzer warnings and test
   failures are likely to remain (see section 2).
2. **No APK check in CI.** Adding it needs a token allowed to edit workflow files.
   The check is ready as `tooling/verify_apk_pdfs.py` (never run) and as a Dart
   test (`generated_pdfs_bundle_test.dart`) that checks the asset bundle, not the
   APK.
3. **Not redesigned yet**: search (its input border overrides the theme, it uses a
   deprecated dropdown parameter and rescans the whole catalog on every
   keystroke), study planner (not even audited), sample-question library screen,
   PDF reader has no jump-to-page.
4. **Content audit incomplete**: only Art was read in full; the other 12 packs are
   covered only by the repository's existing structural tests. Textbook accuracy
   cannot be verified offline.
5. Numbers are shown in Persian digits in settings and the PDF feature but in Latin
   digits in the exam screens (existing tests pin the Latin form).
6. The subject page imports quiz providers (small cross-feature coupling).
7. The mixed-exam intro text says "this subject".
8. `open_filex` is declared in `pubspec.yaml` but unused (also unused on `main`).
9. PDF "download" progress covers the write only; the asset is read into memory
   first. A full disk is detected only when the write fails.
10. Sharing or exporting a PDF out of the app needs a plugin and was not added.
11. Deprecated `value:` parameter still used by a dropdown in the content library
    (analyzer info only).

## 7. Roadmap (one batch at a time)

- **Batch B - get CI feedback.** See section 0: open a draft pull request into
  `main` (never merge) once the owner permits it, read the check runs, fix root
  causes, record real results. Nothing below should be called working before this.
- **Batch C - content audit.** Read the remaining 12 packs one at a time, record
  findings in `docs/CONTENT_AUDIT.md` (duplicates, empty fields, page ranges,
  question quality). Change no content without a source.
- **Batch D - search screen.** Follow the theme, remove the per-keystroke full
  scan, keep every behaviour pinned by `widget_test.dart`.
- **Batch E - study planner.** Audit first, then restyle; read its test first.
- **Batch F - content-library cleanup and sample-question library screen.**
- **Batch G - digits decision and final cross-screen review** (RTL, dark mode,
  small screens).
- **Batch H - release checklist**, only after a green CI run and a verified APK.

## 8. How to resume

1. Read section 0 of this file, then the commit log of the branch.
2. Do one batch, commit it, update sections 0, 1, 2, 3, 6 and 7 of this file, then
   commit that too.
3. Never mark an item verified without a passing run of the relevant check.
