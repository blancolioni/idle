with Rose.Command_Line.Launch;
with Rose.Core.Chars;
with Rose.Core.Chars_Metadata;
with Rose.Core.Chars_Streams;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Reader.Client;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Chars_Metadata);

procedure Rose.Core.Chars_Main is
   Call          : Rose.Command_Line.Launch.Launch_Call;
   Input_Client  : aliased Rose.Interfaces.Stream_Reader.Client
     .Stream_Reader_Client;
   Input         : Rose.Core.Chars_Streams.Input.Cursor
     (Input_Client'Access,
      Rose.Core.Chars_Streams.Input.Default_Capacity);
   Output_Client : aliased Rose.Interfaces.Stream_Writer.Client
     .Stream_Writer_Client;
   Output        : Rose.Core.Chars_Streams.Output.Writer
     (Output_Client'Access,
      Rose.Core.Chars_Streams.Output.Default_Capacity);
begin
   begin
      Rose.Command_Line.Launch.Declare_Cap (Call, "Input", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Output", 1);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Interfaces.Stream_Reader.Client.Open_Cap_Set
        (Input_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Interfaces.Stream_Writer.Client.Open_Cap_Set
        (Output_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Input.Start;
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Chars");
      Rose.Core.Chars (Input => Input, Output => Output);
      Output.Flush;
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Chars_Main;
