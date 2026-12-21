package Editor.Fonts.Init is

   procedure Initialize;

   function Is_Initialized return Boolean;

   --  Draw with the font the settings choose: once initialized, the font is
   --  loaded again when the choice changes what Font_Config.Font_Path gives.
   --
   --  @param Path A font file (perhaps File#N), or "" for automatic.
   procedure Use_Font (Path : String);

end Editor.Fonts.Init;
