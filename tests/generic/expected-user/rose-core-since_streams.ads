with Rose.Interfaces.Stamps;
with Rose.Lists.Any;
with Rose.Lists.Any.Views;

package Rose.Core.Since_Streams is

   package T renames Rose.Lists.Any;

   package Dated_View is
     new Rose.Lists.Any.Views
       (Target         => Rose.Interfaces.Stamps.Dated,
        Fields         => Rose.Interfaces.Stamps.Dated_Fields,
        Encoded_Length => Rose.Interfaces.Stamps.Encoded_Length,
        Encode         => Rose.Interfaces.Stamps.Encode,
        Decode         => Rose.Interfaces.Stamps.Decode);

   function To_Dated
     (Position : T.Cursor)
      return Rose.Interfaces.Stamps.Dated
      renames Dated_View.To_Target;

end Rose.Core.Since_Streams;
