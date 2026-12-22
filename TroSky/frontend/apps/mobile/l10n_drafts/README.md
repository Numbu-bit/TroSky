# Draft translations

French is in the app (`lib/l10n/app_fr.arb`, decision 88), written by a machine. When a French speaker
has checked every line, set its `"@@x-status"` to `"checked by <initials or role>, <date>"` and take
`fr` out of `draftArbs` in `tool/l10n_sheet.dart`. Every new line in `app_en.arb` needs its French too:
`test/app/french_test.dart` fails until it is there.

Twi (`app_tw.arb`), Ga (`app_gaa.arb`) and Ewe (`app_ee.arb`). **None of this is in the app.** The
Twi lines were written by a machine as a starting point and may be wrong; Ga and Ewe are empty.

## Translate

1. From `apps/mobile`, make the sheet: `dart run tool/l10n_sheet.dart export l10n_drafts/l10n_sheet.csv`.
   It has every line of English, what it is for, and a column per language.
2. A native speaker fills in or corrects a column. Keep everything in `{braces}` exactly as it is.
   An empty cell shows English in the app, except in French: there every line must be filled in.
3. Bring it back: `dart run tool/l10n_sheet.dart import l10n_drafts/l10n_sheet.csv`. It refuses a line
   whose `{braces}` differ from the English, in any plural form, and names it. A `'` before a line
   that starts with `+` only keeps the spreadsheet from running it; leave it.

Start with the safety text (keys that begin with `sos`), then payments, then booking.

## Switch a language on

1. A native speaker has checked every line: set `"@@x-status"` to `"checked by <initials or role>, <date>"`.
   This repository is public: no full names.
2. Move the file to `lib/l10n/` and run `flutter gen-l10n`.

3. Take the language out of `draftArbs` in `tool/l10n_sheet.dart`, and add it to the "English, then French"
   test in `test/app/app_language_test.dart`.

Dates stay in English for a language Flutter has no month names in (`dateLocale`). The Language screen turns into a picker, and phones set to that language open in it.
