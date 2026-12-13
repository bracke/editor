with I18N.Normalization;

with Guikit.Sort_Keys;
with Guikit.Unicode_Folding;

package body Editor.Name_Folding is

   --  NFC where the i18n data is installed (share/i18n, located by
   --  Editor.Localization.Locate_Locale_Data); without it the text is folded
   --  as it is.
   function Compose (Text : String) return String is
     (if I18N.Normalization.Available then I18N.Normalization.Normalize (Text, I18N.Normalization.NFC) else Text);

   package Unicode is new Guikit.Unicode_Folding (Compose);

   function Is_Ascii (Text : String) return Boolean is
     (for all Item of Text => Character'Pos (Item) < 128);

   function Fold_Case (Text : String) return String is
   begin
      --  ASCII folds the same either way, without reaching for NFC data: the
      --  common case, asked on every keystroke for every name.
      if Is_Ascii (Text) then
         declare
            Result : String := Text;
         begin
            for Item of Result loop
               if Item in 'A' .. 'Z' then
                  Item := Character'Val (Character'Pos (Item) + 32);
               end if;
            end loop;
            return Result;
         end;
      end if;
      return Unicode.Fold_Case (Text);
   end Fold_Case;

   function Sort_Key (Text : String) return String renames Guikit.Sort_Keys.Fold_For_Sort;

end Editor.Name_Folding;
