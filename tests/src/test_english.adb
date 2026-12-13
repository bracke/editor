with Ada.Environment_Variables;

with Editor.Localization;

package body Test_English is
begin
   Ada.Environment_Variables.Set ("LC_ALL", "C.UTF-8");
   Editor.Localization.Reread_Locale_Environment;
   --  The i18n data the program bundles, as bin/editor finds it.
   Editor.Localization.Locate_Locale_Data;
end Test_English;
