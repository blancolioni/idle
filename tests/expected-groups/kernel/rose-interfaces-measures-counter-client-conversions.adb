with Rose.Invocation;
with Rose.System_Calls;

package body Rose.Interfaces.Measures.Counter.Client.Conversions is

   --------------
   -- To_Named --
   --------------

   function To_Named
     (Item : Counter_Client)
      return Rose.Interfaces.Common.Named.Client.Named_Client
   is
      use type Rose.Capabilities.Capability;
      Params : aliased Rose.Invocation.Invocation_Record;
      Result : Rose.Interfaces.Common.Named.Client.Named_Client;
   begin
      if Item.Interface_Cap = Rose.Capabilities.Null_Capability then
         Rose.Interfaces.Common.Named.Client.Open_Cap_Set (Result, Item.Badge);
      else
         Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
         Rose.System_Calls.Send_Endpoint (Params, Named_Interface);
         Rose.System_Calls.Receive_Caps (Params, 1);
         Rose.System_Calls.Invoke_Capability (Params);
         Rose.Interfaces.Common.Named.Client.Open
           (Result,
            Rose.Invocation.Sent_Cap (Params, 0));
      end if;
      return Result;
   end To_Named;

end Rose.Interfaces.Measures.Counter.Client.Conversions;
