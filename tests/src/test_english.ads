--  The suites check the editor's English: its messages, labels and command names
--  as its code writes them. Elaborating this package makes the process speak
--  English whatever locale the shell that ran it speaks (LC_ALL=C.UTF-8, which
--  Guikit.Locales reads as en), so a German or Arabic desktop does not turn every
--  label a test compares into a translation. The localization suite asks for
--  other locales by name.
package Test_English is
   pragma Elaborate_Body;
end Test_English;
