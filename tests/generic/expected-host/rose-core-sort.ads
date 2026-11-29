with Rose.Core.Sort_Streams;

procedure Rose.Core.Sort
  (Key        : Rose.Core.Sort_Streams.T.Field;
   Input      : in out Rose.Core.Sort_Streams.T.Cursor;
   Output     : in out Rose.Core.Sort_Streams.T.Writer;
   Descending : Boolean := False);
