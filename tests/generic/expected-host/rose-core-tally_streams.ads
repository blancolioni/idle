with Rose.Interfaces.Catalogue;
with Rose.Lists.Typed;

package Rose.Core.Tally_Streams is

   package Input is
     new Rose.Lists.Typed
       (Element_Type   => Rose.Interfaces.Catalogue.Item_Info,
        Type_Id        => Rose.Interfaces.Catalogue.Item_Info_Type_Id,
        Fields         => Rose.Interfaces.Catalogue.Item_Info_Fields,
        Encoded_Length => Rose.Interfaces.Catalogue.Encoded_Length,
        Encode         => Rose.Interfaces.Catalogue.Encode,
        Decode         => Rose.Interfaces.Catalogue.Decode);

end Rose.Core.Tally_Streams;
