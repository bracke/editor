with Ada.Directories;

with Hostkit.Fs;
with Hostkit.Resources;

package body Editor.Localization is

   function Has_Text (Key : String) return Boolean is
     (Guikit.Localization.Text (Key, "en") /= Key);

   function Share_Root return String is
      Catalog : constant String := Hostkit.Resources.Beside_Executable ("share/editor.catalog");
   begin
      return
        (if Catalog /= "" then Ada.Directories.Containing_Directory (Catalog)
         else Hostkit.Fs.Join (Hostkit.Fs.Own_Executable_Directory, "share"));
   end Share_Root;

   procedure Locate_Locale_Data is
   begin
      Guikit.Locales.Locate_Locale_Data (Share_Root & "/i18n");
   end Locate_Locale_Data;

begin
   Guikit.Localization.Configure
     (Catalogue        => Share_Root & "/editor.catalog",
      Locale_Directory => Share_Root & "/locales",
      Prefix           => "editor",
      Names            => [Guikit.Localization.Argument_Of ("app", Application_Name)]);
end Editor.Localization;
