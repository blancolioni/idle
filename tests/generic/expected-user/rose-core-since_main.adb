with Rose.Command_Line.Launch;
with Rose.Core.Since;
with Rose.Core.Since_Metadata;
with Rose.Core.Since_Streams;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Reader.Client;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Since_Metadata);

procedure Rose.Core.Since_Main is
   Call          : Rose.Command_Line.Launch.Launch_Call;
   Input_Client  : aliased Rose.Interfaces.Stream_Reader.Client
     .Stream_Reader_Client;
   Input         : Rose.Core.Since_Streams.T.Cursor
     (Input_Client'Access,
      Rose.Core.Since_Streams.T.Default_Capacity);
   Output_Client : aliased Rose.Interfaces.Stream_Writer.Client
     .Stream_Writer_Client;
   Output        : Rose.Core.Since_Streams.T.Writer
     (Output_Client'Access,
      Rose.Core.Since_Streams.T.Default_Capacity);
begin
   begin
      Rose.Command_Line.Launch.Declare_Natural (Call, "Least", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Input", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Output", 1);
      Rose.Command_Line.Launch.Declare_String (Call, "T_View", 1);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Interfaces.Stream_Reader.Client.Open_Cap_Set
        (Input_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Interfaces.Stream_Writer.Client.Open_Cap_Set
        (Output_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Input.Start;
      Output.Start (Like => Input);
      Rose.Core.Since_Streams.Dated_View.Set
        (Input,
         Rose.Command_Line.Launch.String_Argument (Call, 1));
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Since");
      Rose.Core.Since
        (Least => Rose.Command_Line.Launch.Natural_Argument (Call, 0),
         Input => Input,
         Output => Output);
      Output.Flush;
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Since_Main;
