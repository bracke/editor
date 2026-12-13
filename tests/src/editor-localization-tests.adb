with Ada.Calendar;
with Ada.Strings.Fixed;

with AUnit.Assertions; use AUnit.Assertions;

with Guikit.Display_Text;

with Editor.Interface_Text;

package body Editor.Localization.Tests is

   --  The literals below are UTF-8, as the catalogues and the drawn text are:
   --  the test sources are compiled byte for byte.

   procedure Assert_Equal (Actual, Expected, Message : String) is
   begin
      Assert (Actual = Expected, Message & ": expected """ & Expected & """, got """ & Actual & """");
   end Assert_Equal;

   function Contains (Text, Pattern : String) return Boolean is
     (Ada.Strings.Fixed.Index (Text, Pattern) > 0);

   Unknown : constant String := "Unknown argument: {argument}";

   procedure Test_Fallback (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      German : constant String := Text ("ui.no_project_open", "de");
   begin
      Assert (Has_Text ("ui.no_project_open"), "the base catalogue is found beside the test program");
      Assert_Equal (Text ("ui.no_project_open", "en"), "No project open", "the English base");
      Assert (German /= "No project open" and then German /= "ui.no_project_open", "German has its own words");
      Assert_Equal (Text ("ui.no_project_open", "de_AT"), German, "de_AT falls back to de");
      Assert_Equal (Text ("ui.no_project_open", "de-AT.UTF-8"), German, "a POSIX locale name is normalized");
      Assert_Equal (Text ("ui.no_project_open", "xx"), "No project open", "an unknown locale reads English");
      Assert_Equal (Text ("no.such.key", "de"), "no.such.key", "a missing message is its key");
      Assert_Equal (Text ("window.title", "de"), Application_Name, "the program's name is not translated");
      Assert_Equal (Text ("window.title", "ar"), "Editor", "not even in Arabic");
   end Test_Fallback;

   procedure Test_Arguments (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      English : constant String := Text ("cli.error.unknown_argument", "argument", "--frob", "en");
      German  : constant String := Text ("cli.error.unknown_argument", "argument", "--frob", "de");
   begin
      Assert_Equal (English, "Unknown argument: --frob", "an argument in English");
      Assert (Contains (German, "--frob") and then German /= English, "an argument in German: " & German);
      Assert_Equal
        (Text ("cli.error.unknown_argument", "argument", "--frob", "de_AT"), German, "and in Austria");
      Assert (Unknown /= German, "the pattern is filled in");
      Assert_Equal (Label_Value ("Size", "4 B", "en"), "Size: 4 B", "a label and its value");
   end Test_Arguments;

   --  The catalogue holds no plural forms yet: messages' catalog_check cannot
   --  compare a "{count, plural, ...}" message's arguments with a translation's,
   --  so each count is worded to read right for any number, and Count_Text
   --  fills it in.
   procedure Test_Counts (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      German : constant String := Count_Text ("ui.tpl.find_matches", 1_000, "de");
   begin
      Assert_Equal (Count_Text ("ui.tpl.carets", 3, "en"), "3 carets", "a count in English");
      Assert_Equal (Count_Text ("ui.tpl.find_matches", 1_000, "en"), "Find: 1000 matches", "a large count");
      Assert (Contains (German, "1000") and then not Contains (German, "Find:"), "a German count: " & German);
      Assert_Equal (Count_Text ("ui.tpl.find_matches", 1_000, "de_AT"), German, "and in Austria");
      Assert (Contains (Count_Text ("ui.tpl.find_matches", 3, "ar"), "3") or else
              Contains (Count_Text ("ui.tpl.find_matches", 3, "ar"), "٣"), "an Arabic count");
   end Test_Counts;

   procedure Test_Interface_Text (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      use Editor.Interface_Text;
      German_Open : constant String :=
        Text ("ui.tpl.could_not_open_reason",
              Arguments =>
                [Argument_Of ("file", "main.adb"), Argument_Of ("reason", Text ("ui.file_not_found_lower", "de"))],
              Locale    => "de");
   begin
      Assert_Equal (Keyed ("ui.no_project_open", "No project open", "en"), "No project open",
                    "English stays as the code writes it");
      Assert_Equal (Keyed ("ui.no_project_open", "No project open", "de"), Text ("ui.no_project_open", "de"),
                    "a keyed text in German");
      Assert_Equal (Keyed ("ui.no.such.key", "Something", "de"), "Something", "a key the catalogue lacks");
      Assert (Contains (German_Open, "main.adb") and then not Contains (German_Open, "Could not open")
              and then not Contains (German_Open, "file not found"),
              "a message with a file name is German throughout: " & German_Open);
      Assert_Equal
        (Text ("ui.tpl.replaced_matches_in_files_files_failed",
               Arguments =>
                 [Argument_Of ("total_replaced", "5"), Argument_Of ("changed_files", "3"),
                  Argument_Of ("failed_files", "1")],
               Locale    => "en"),
         "Replaced 5 matches in 3 files; 1 files failed.",
         "the counts in a replace summary are spaced from the words around them");
      Assert (Columns ("Größe") = 5, "columns count characters, not bytes");
      Assert_Equal (Head ("Größe", 3), "Grö", "a head is cut between characters");
   end Test_Interface_Text;

   procedure Test_Sizes_And_Dates (T : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (T);
      package D renames Guikit.Display_Text;
      Moment : constant Ada.Calendar.Time := Ada.Calendar.Time_Of (2026, 3, 5, 14.0 * 3600.0 + 30.0 * 60.0);
      use type Ada.Calendar.Time;
   begin
      Assert_Equal (D.Size_Text (1_500_000, "en"), "1.5 MB", "an English size");
      Assert_Equal (D.Size_Text (1_500_000, "de"), "1,5 MB", "a German size");
      Assert_Equal (D.Size_Text (1_500_000, "ar"), "١٫٥ م.ب", "an Arabic size, in Arabic-Indic digits");
      Assert_Equal (D.Grouped_Integer_Text (1_234_567, "de"), "1.234.567", "German grouping");
      Assert_Equal (D.Full_Time_Text (Moment, "en"), "Mar 5, 2026 2:30:00 PM", "an English date and time, a narrow no-break space before PM");
      Assert_Equal (D.Full_Time_Text (Moment, "de"), "05.03.2026 14:30:00", "a German date and time");
      Assert_Equal (D.Full_Time_Text (Moment, "ar"), "٠٥‏/٠٣‏/٢٠٢٦ ٢:٣٠:٠٠ م", "an Arabic date and time");
      Assert_Equal (D.Humanized_Time_Text (Moment, Moment + 10.0, "de"), "Jetzt", "within a minute, in German");
   end Test_Sizes_And_Dates;

   overriding function Name (T : Localization_Test_Case) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Editor.Localization");
   end Name;

   overriding procedure Register_Tests (T : in out Localization_Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Fallback'Access, "regional to language to English fallback");
      Register_Routine (T, Test_Arguments'Access, "a message with an argument");
      Register_Routine (T, Test_Counts'Access, "a count in each locale's digits");
      Register_Routine (T, Test_Interface_Text'Access, "interface text translated by key");
      Register_Routine (T, Test_Sizes_And_Dates'Access, "sizes, numbers and dates in en, de and ar");
   end Register_Tests;

end Editor.Localization.Tests;
