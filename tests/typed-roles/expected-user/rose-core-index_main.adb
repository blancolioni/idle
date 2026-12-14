with Rose.Command_Line.Launch;
with Rose.Core.Index;
with Rose.Core.Index_Metadata;
with Rose.Core.Index_Streams;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Index_Metadata);

procedure Rose.Core.Index_Main is
   Call                   : Rose.Command_Line.Launch.Launch_Call;
   Standard_Output_Client : aliased Rose.Interfaces.Stream_Writer.Client
     .Stream_Writer_Client;
   Standard_Output        : Rose.Core.Index_Streams.Standard_Output.Writer
     (Standard_Output_Client'Access,
      Rose.Core.Index_Streams.Standard_Output.Default_Capacity);
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Output", 0);
      Rose.Command_Line.Launch.Declare_Natural (Call, "Count", 0, 3);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Interfaces.Stream_Writer.Client.Open_Cap_Set
        (Standard_Output_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Index");
      Rose.Core.Index
        (Standard_Output => Standard_Output,
         Count => Rose.Command_Line.Launch.Natural_Argument (Call, 0));
      Standard_Output.Flush;
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Index_Main;
