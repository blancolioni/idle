with Rose.Interfaces.Common.Named;
with Rose.Interfaces.Files.Directory;
with Rose.Interfaces.Measures.Counter;

procedure Rose.Core.Tally
  (Counter_Service : in out
     Rose.Interfaces.Measures.Counter.Counter_Object'Class;
   Test_Library    : in out
     Rose.Interfaces.Files.Directory.Directory_Object'Class;
   Other_Library   : in out
     Rose.Interfaces.Files.Directory.Directory_Object'Class;
   Label           : in out Rose.Interfaces.Common.Named.Named_Object'Class;
   Source          : in out Rose.Interfaces.Common.Named.Named_Object'Class);
