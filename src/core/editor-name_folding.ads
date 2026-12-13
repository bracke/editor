--  How the editor folds the names a person filters and sorts -- files in
--  Quick Open, symbols in the outline, open buffers: full Unicode case folding
--  (Guikit.Unicode_Folding) over i18n's NFC, so a query in any script matches
--  and a name stored decomposed matches the composed letters a user types, and
--  an accent-folded sort key (Guikit.Sort_Keys), so an umlaut name sorts beside
--  its base letter. The same folding files, archive and the launcher use. Not
--  for searching code: find and replace in a buffer and project search keep
--  their own matching.
package Editor.Name_Folding is

   --  Text folded for a case-insensitive match (for comparing only; its length
   --  can differ from Text's).
   --
   --  @param Text UTF-8 text.
   --  @return The folded text.
   function Fold_Case (Text : String) return String;

   --  A case-insensitive, accent-folded key a list of names sorts by.
   --
   --  @param Text UTF-8 text.
   --  @return The key; compare keys with "<".
   function Sort_Key (Text : String) return String;

end Editor.Name_Folding;
