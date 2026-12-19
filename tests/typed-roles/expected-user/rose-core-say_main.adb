with Rose.Command_Line.Launch;
with Rose.Core.Say;
with Rose.Core.Say_Metadata;
with Rose.Core.Say_Streams;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Say_Metadata);

procedure Rose.Core.Say_Main is
   Call                   : Rose.Command_Line.Launch.Launch_Call;
   Standard_Output_Client : aliased Rose.Interfaces.Stream_Writer.Client
     .Stream_Writer_Client;
   Standard_Output        : Rose.Core.Say_Streams.Standard_Output.Writer
     (Standard_Output_Client'Access,
      Rose.Core.Say_Streams.Standard_Output.Default_Capacity);
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Output", 0);
      Rose.Command_Line.Launch.Declare_Natural (Call, "Count", 0, 1);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Interfaces.Stream_Writer.Client.Open_Cap_Set
        (Standard_Output_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Say");
      Rose.Core.Say
        (Standard_Output => Standard_Output,
         Count => Rose.Command_Line.Launch.Natural_Argument (Call, 0));
      Standard_Output.Flush;
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Say_Main;
