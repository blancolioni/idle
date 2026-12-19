with Rose.Command_Line.Launch;
with Rose.Core.Upper;
with Rose.Core.Upper_Metadata;
with Rose.Core.Upper_Streams;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Reader.Client;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Upper_Metadata);

procedure Rose.Core.Upper_Main is
   Call                   : Rose.Command_Line.Launch.Launch_Call;
   Standard_Input_Client  : aliased Rose.Interfaces.Stream_Reader.Client
     .Stream_Reader_Client;
   Standard_Input         : Rose.Core.Upper_Streams.Standard_Input.Cursor
     (Standard_Input_Client'Access,
      Rose.Core.Upper_Streams.Standard_Input.Default_Capacity);
   Standard_Output_Client : aliased Rose.Interfaces.Stream_Writer.Client
     .Stream_Writer_Client;
   Standard_Output        : Rose.Core.Upper_Streams.Standard_Output.Writer
     (Standard_Output_Client'Access,
      Rose.Core.Upper_Streams.Standard_Output.Default_Capacity);
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Input", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Output", 1);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Standard_Error", 2);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Interfaces.Stream_Reader.Client.Open_Cap_Set
        (Standard_Input_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Interfaces.Stream_Writer.Client.Open_Cap_Set
        (Standard_Output_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Rose.Command_Line.Launch.Use_Role (Call, "Standard_Error", 2);
      Standard_Input.Start;
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Upper");
      Rose.Core.Upper
        (Standard_Input => Standard_Input,
         Standard_Output => Standard_Output);
      Standard_Output.Flush;
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Upper_Main;
