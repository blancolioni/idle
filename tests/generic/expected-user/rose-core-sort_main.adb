with Rose.Command_Line.Launch;
with Rose.Core.Sort;
with Rose.Core.Sort_Metadata;
with Rose.Core.Sort_Streams;
with Rose.Interfaces.Objects;
with Rose.Interfaces.Stream_Reader.Client;
with Rose.Interfaces.Stream_Writer.Client;
pragma Unreferenced (Rose.Core.Sort_Metadata);

procedure Rose.Core.Sort_Main is
   Call          : Rose.Command_Line.Launch.Launch_Call;
   Key           : Rose.Core.Sort_Streams.T.Field;
   Input_Client  : aliased Rose.Interfaces.Stream_Reader.Client
     .Stream_Reader_Client;
   Input         : Rose.Core.Sort_Streams.T.Cursor
     (Input_Client'Access,
      Rose.Core.Sort_Streams.T.Default_Capacity);
   Output_Client : aliased Rose.Interfaces.Stream_Writer.Client
     .Stream_Writer_Client;
   Output        : Rose.Core.Sort_Streams.T.Writer
     (Output_Client'Access,
      Rose.Core.Sort_Streams.T.Default_Capacity);
begin
   begin
      Rose.Command_Line.Launch.Declare_String (Call, "Key", 1);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Input", 0);
      Rose.Command_Line.Launch.Declare_Cap (Call, "Output", 1);
      Rose.Command_Line.Launch.Declare_Boolean (Call, "Descending", 0, False);
      Rose.Command_Line.Launch.Receive (Call);
      Rose.Interfaces.Stream_Reader.Client.Open_Cap_Set
        (Input_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 0));
      Rose.Interfaces.Stream_Writer.Client.Open_Cap_Set
        (Output_Client,
         Rose.Command_Line.Launch.Cap_Argument (Call, 1));
      Input.Start;
      Key :=
        Rose.Core.Sort_Streams.T.Find
          (Input,
           Rose.Command_Line.Launch.String_Argument (Call, 1));
      Output.Start (Like => Input);
      Rose.Command_Line.Launch.Set_Command_Line ("Rose.Core.Sort");
      Rose.Core.Sort
        (Key => Key,
         Input => Input,
         Output => Output,
         Descending => Rose.Command_Line.Launch.Boolean_Argument (Call, 0));
      Output.Flush;
      Rose.Command_Line.Launch.Complete (Call);
   exception
      when Rose.Interfaces.Objects.Interrupted =>
         Rose.Command_Line.Launch.Fail (Call, "interrupted");
   end;
end Rose.Core.Sort_Main;
