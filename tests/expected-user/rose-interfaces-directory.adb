with Rose.Lists.Values;

package body Rose.Interfaces.Directory is

   -----------
   -- Image --
   -----------

   function Image
     (Item : File_Kind)
      return String
   is (Rose.Lists.Values.Literal_Image
     (File_Kind'Pos (Item),
      "directory ordinary_file special_file"));

   -----------
   -- Value --
   -----------

   function Value
     (Text : String)
      return File_Kind
   is (File_Kind'Val
     (Rose.Lists.Values.Literal_Position
        (Text,
         "directory ordinary_file special_file")));

end Rose.Interfaces.Directory;
