with AUnit.Test_Cases;

package Editor.Screen_Reader.Tests is

   type Screen_Reader_Test_Case is new AUnit.Test_Cases.Test_Case with null record;

   overriding function Name
     (T : Screen_Reader_Test_Case) return AUnit.Message_String;

   overriding procedure Register_Tests
     (T : in out Screen_Reader_Test_Case);

end Editor.Screen_Reader.Tests;
