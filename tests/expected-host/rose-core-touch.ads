with Rose.Interfaces.File;
with Rose.Interfaces.Writable_Directory;

procedure Rose.Core.Touch
  (Name      : String;
   Directory : in out
     Rose.Interfaces.Writable_Directory.Writable_Directory_Object'Class;
   Template  : in out Rose.Interfaces.File.File_Object'Class);
