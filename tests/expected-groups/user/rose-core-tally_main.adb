with Rose.Command_Line.Launch;
with Rose.Core.Tally;
with Rose.Core.Tally_Metadata;
with Rose.Interfaces.Common.Named.Client;
with Rose.Interfaces.Files.Directory.Client;
with Rose.Interfaces.Measures.Counter.Client;
with Rose.Interfaces.Objects;
pragma Unreferenced (Rose.Core.Tally_Metadata);

procedure Rose.Core.Tally_Main is
   Call            : Rose.Command_Line.Launch.Launch_Call;
   Counter_Service : Rose.Interfaces.Measures.Counter.Client.Counter_Client;
   Test_Library    : Rose.Interfaces.Files.Directory.Client.Directory_Client;
   Other_Library   : Rose.Interfaces.Files.Directory.Client.Directory_Client;
   Label           : Rose.Interfaces.Common.Named.Client.Named_Client;
   Source          : Rose.Interfaces.Common.Named.Client.Named_Client;
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap
        (Call,
         "Measures.Counter_Service",
         0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Language.Test_Library", 1);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Language.Other_Library", 2);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Label", 3, True);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Source", 4);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Command_Line.Launch.Use_Role (Call, "Measures.Counter_Service", 0);
      Rose.Interfaces.Measures.Counter.Client.Open
        (Counter_Service,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Command_Line.Launch.Use_Library (Call, "Language.Test", 1);
      Rose.Interfaces.Files.Directory.Client.Open
        (Test_Library,
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Rose.Command_Line.Launch.Use_Library (Call, "Language.Other", 2);
      Rose.Interfaces.Files.Directory.Client.Open
        (Other_Library,
         Rose.Command_Line.Launch.Cap_Argument (Call, 2));
      Rose.Interfaces.Common.Named.Client.Open
        (Label,
         Rose.Command_Line.Launch.Cap_Argument (Call, 3));
      Rose.Interfaces.Common.Named.Client.Open_Cap_Set
        (Source,
         Rose.Command_Line.Launch.Cap_Argument (Call, 4));
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Tally");
      Rose.Core.Tally
        (Counter_Service => Counter_Service,
         Test_Library => Test_Library,
         Other_Library => Other_Library,
         Label => Label,
         Source => Source);
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Tally_Main;
