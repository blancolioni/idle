with Rose.Interfaces.Objects;
with Rose.Invocation;
with Rose.System_Calls;
with Rose.System_Calls.Reasons;

package body Rose.Interfaces.Signed.Client is

   use type Rose.Invocation.Invocation_Error;

   procedure Load (Item : in out Signed_Client);

   ------------
   -- Bounds --
   ------------

   overriding procedure Bounds
     (Item : in out Signed_Client;
      Low  : out Standard.Interfaces.Integer_64;
      High : out Standard.Interfaces.Integer_64)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Bounds);
      Rose.System_Calls.Receive_Words
        (Params,
         2 * Rose.Invocation.Word_64_Words);
      if Item.Bounds = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Signed.Bounds";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Signed.Bounds",
              Params);
      end if;
      Low := Rose.System_Calls.Get_Integer_64 (Params, 0);
      High :=
        Rose.System_Calls.Get_Integer_64
          (Params,
           Rose.Invocation.Word_64_Words);
   end Bounds;

   -----------
   -- Clamp --
   -----------

   overriding function Clamp
     (Item  : in out Signed_Client;
      Value : Standard.Interfaces.Integer_32;
      Low   : Standard.Interfaces.Integer_32)
      return Standard.Interfaces.Integer_32
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Clamp);
      Rose.System_Calls.Send_Integer_32 (Params, Value);
      Rose.System_Calls.Send_Integer_32 (Params, Low);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Clamp = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Signed.Clamp";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Signed.Clamp",
              Params);
      end if;
      return Rose.System_Calls.Get_Integer_32 (Params, 0);
   end Clamp;

   -----------
   -- Close --
   -----------

   procedure Close (Client : in out Signed_Client) is
   begin
      if Client.Is_Open then
         Rose.System_Calls.Delete_Cap (Client.Clamp);
         Rose.System_Calls.Delete_Cap (Client.Position);
         Rose.System_Calls.Delete_Cap (Client.Offset);
         Rose.System_Calls.Delete_Cap (Client.Difference);
         Rose.System_Calls.Delete_Cap (Client.Bounds);
      end if;
      Client.Is_Open := False;
      Rose.System_Calls.Delete_Cap (Client.Interface_Cap);
   end Close;

   ----------------
   -- Difference --
   ----------------

   overriding function Difference
     (Item  : in out Signed_Client;
      Left  : Standard.Interfaces.Integer_64;
      Right : Standard.Interfaces.Integer_64)
      return Standard.Interfaces.Integer_64
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Difference);
      Rose.System_Calls.Send_Integer_64 (Params, Left);
      Rose.System_Calls.Send_Integer_64 (Params, Right);
      Rose.System_Calls.Receive_Words (Params, Rose.Invocation.Word_64_Words);
      if Item.Difference = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Signed.Difference";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Signed.Difference",
              Params);
      end if;
      return Rose.System_Calls.Get_Integer_64 (Params, 0);
   end Difference;

   --------------
   -- From_Cap --
   --------------

   function From_Cap
     (Cap : Rose.Capabilities.Capability)
      return Signed_Client
   is (Signed_Client'(Interface_Cap => Cap, others => <>));

   --------------------
   -- Get_Bounds_Cap --
   --------------------

   function Get_Bounds_Cap
     (Item : in out Signed_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Bounds;
   end Get_Bounds_Cap;

   -------------------
   -- Get_Clamp_Cap --
   -------------------

   function Get_Clamp_Cap
     (Item : in out Signed_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Clamp;
   end Get_Clamp_Cap;

   ------------------------
   -- Get_Difference_Cap --
   ------------------------

   function Get_Difference_Cap
     (Item : in out Signed_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Difference;
   end Get_Difference_Cap;

   -----------------------
   -- Get_Interface_Cap --
   -----------------------

   function Get_Interface_Cap
     (Item : Signed_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

   --------------------
   -- Get_Offset_Cap --
   --------------------

   function Get_Offset_Cap
     (Item : in out Signed_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Offset;
   end Get_Offset_Cap;

   ----------------------
   -- Get_Position_Cap --
   ----------------------

   function Get_Position_Cap
     (Item : in out Signed_Client)
      return Rose.Capabilities.Capability
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Item.Position;
   end Get_Position_Cap;

   --------------------------
   -- Has_Bounds_Operation --
   --------------------------

   function Has_Bounds_Operation
     (Item : in out Signed_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Bounds,
         Rose.Capabilities.Null_Capability);
   end Has_Bounds_Operation;

   -------------------------
   -- Has_Clamp_Operation --
   -------------------------

   function Has_Clamp_Operation (Item : in out Signed_Client) return Boolean is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Clamp,
         Rose.Capabilities.Null_Capability);
   end Has_Clamp_Operation;

   ------------------------------
   -- Has_Difference_Operation --
   ------------------------------

   function Has_Difference_Operation
     (Item : in out Signed_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Difference,
         Rose.Capabilities.Null_Capability);
   end Has_Difference_Operation;

   --------------------------
   -- Has_Offset_Operation --
   --------------------------

   function Has_Offset_Operation
     (Item : in out Signed_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Offset,
         Rose.Capabilities.Null_Capability);
   end Has_Offset_Operation;

   ----------------------------
   -- Has_Position_Operation --
   ----------------------------

   function Has_Position_Operation
     (Item : in out Signed_Client)
      return Boolean
   is
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      return Rose.Capabilities."/="
        (Item.Position,
         Rose.Capabilities.Null_Capability);
   end Has_Position_Operation;

   ----------
   -- Load --
   ----------

   procedure Load (Item : in out Signed_Client) is
      Params     : aliased Rose.Invocation.Invocation_Record;
      Caps       : Rose.Capabilities.Capability_Array (1 .. Subprogram_Count);
      Index      : Natural := 0;
      First      : Natural := Natural'Last;
      Bind_Ids   : constant Rose.System_Calls.Endpoint_Id_Array :=
        (Clamp_Endpoint,
         Position_Endpoint,
         Offset_Endpoint,
         Difference_Endpoint,
         Bounds_Endpoint);
      Bind_Error : Rose.Invocation.Invocation_Error;
   begin
      Rose.System_Calls.Bind
        (Item.Interface_Cap,
         Bind_Ids (1 .. 4),
         Caps (1 .. 4),
         Bind_Error);
      if Bind_Error = Rose.Invocation.OK then
         Rose.System_Calls.Bind
           (Item.Interface_Cap,
            Bind_Ids (5 .. 5),
            Caps (5 .. 5),
            Bind_Error);
      end if;
      if Bind_Error /= Rose.Invocation.OK
        and then Bind_Error /= Rose.Invocation.Invalid_Operation
      then
         raise Rose.Interfaces.Objects.Invocation_Error with "Signed.Open";
      end if;
      if Bind_Error = Rose.Invocation.Invalid_Operation then
         for Cap of Caps loop
            if First > Index
              or else Index - First >= Rose.Invocation.Max_Capabilities
            then
               First := Index;
               Rose.System_Calls.Initialize_Send (Params, Item.Interface_Cap);
               Rose.System_Calls.Send_Word (Params, Natural (0));
               Rose.System_Calls.Send_Word (Params, First);
               Rose.System_Calls.Send_Word
                 (Params,
                  Natural'Min
                    (Rose.Invocation.Max_Capabilities,
                     Subprogram_Count - First));
               Rose.System_Calls.Receive_Caps
                 (Params,
                  Natural'Min
                    (Rose.Invocation.Max_Capabilities,
                     Subprogram_Count - First));
               Rose.System_Calls.Invoke_Capability (Params);
               if Params.Control.Flags (Rose.Invocation.Error)
                 and then Params.Control.Error = Rose.Invocation.Interrupted
               then
                  raise Rose.Interfaces.Objects.Interrupted with "Signed.Open";
               end if;
               if Params.Control.Flags (Rose.Invocation.Error) then
                  raise Rose.Interfaces.Objects.Invocation_Error
                    with Rose.System_Calls.Reasons.Failure_Message
                      ("Signed.Open",
                       Params);
               end if;
            end if;
            Cap :=
              Rose.Invocation.Sent_Cap
                (Params,
                 Rose.Invocation.Capability_Index (Index - First));
            Index := Index + 1;
         end loop;
      end if;
      Item.Clamp := Caps (Clamp_Index + 1);
      Item.Position := Caps (Position_Index + 1);
      Item.Offset := Caps (Offset_Index + 1);
      Item.Difference := Caps (Difference_Index + 1);
      Item.Bounds := Caps (Bounds_Index + 1);
      Item.Is_Open := True;
   end Load;

   ------------
   -- Offset --
   ------------

   overriding procedure Offset
     (Item    : in out Signed_Client;
      Delta_X : in out Standard.Interfaces.Integer_32)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Offset);
      Rose.System_Calls.Send_Integer_32 (Params, Delta_X);
      Rose.System_Calls.Receive_Words (Params, 1);
      if Item.Offset = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Signed.Offset";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Signed.Offset",
              Params);
      end if;
      Delta_X := Rose.System_Calls.Get_Integer_32 (Params, 0);
   end Offset;

   ----------
   -- Open --
   ----------

   procedure Open
     (Client        : out Signed_Client;
      Interface_Cap : Rose.Capabilities.Capability)
   is
   begin
      Client.Is_Open := False;
      Client.Interface_Cap := Interface_Cap;
   end Open;

   ------------------
   -- Open_Cap_Set --
   ------------------

   procedure Open_Cap_Set
     (Client     : out Signed_Client;
      Clamp      : Rose.Capabilities.Capability;
      Position   : Rose.Capabilities.Capability;
      Offset     : Rose.Capabilities.Capability;
      Difference : Rose.Capabilities.Capability;
      Bounds     : Rose.Capabilities.Capability)
   is
   begin
      Client.Interface_Cap := Rose.Capabilities.Null_Capability;
      Client.Clamp := Clamp;
      Client.Position := Position;
      Client.Offset := Offset;
      Client.Difference := Difference;
      Client.Bounds := Bounds;
      Client.Is_Open := True;
   end Open_Cap_Set;

   --------------
   -- Position --
   --------------

   overriding procedure Position
     (Item  : in out Signed_Client;
      Index : Rose.Words.Word;
      X     : out Standard.Interfaces.Integer_32;
      Y     : out Standard.Interfaces.Integer_32;
      Count : out Natural)
   is
      Params : aliased Rose.Invocation.Invocation_Record;
      use type Rose.Capabilities.Capability;
   begin
      if not Item.Is_Open then
         Load (Item);
      end if;
      Rose.System_Calls.Initialize_Send (Params, Item.Position);
      Rose.System_Calls.Send_Word (Params, Index);
      Rose.System_Calls.Receive_Words (Params, 3);
      if Item.Position = Rose.Capabilities.Null_Capability then
         Params.Control.Flags (Rose.Invocation.Error) := True;
         Params.Control.Error := Rose.Invocation.Invalid_Operation;
      else
         Rose.System_Calls.Invoke_Capability (Params);
      end if;
      if Params.Control.Flags (Rose.Invocation.Error)
        and then Params.Control.Error = Rose.Invocation.Interrupted
      then
         raise Rose.Interfaces.Objects.Interrupted with "Signed.Position";
      end if;
      if Params.Control.Flags (Rose.Invocation.Error) then
         raise Rose.Interfaces.Objects.Invocation_Error
           with Rose.System_Calls.Reasons.Failure_Message
             ("Signed.Position",
              Params);
      end if;
      X := Rose.System_Calls.Get_Integer_32 (Params, 0);
      Y := Rose.System_Calls.Get_Integer_32 (Params, 1);
      Count := Natural (Rose.System_Calls.Get_Word (Params, 2));
   end Position;

   ----------------
   -- Signed_Cap --
   ----------------

   overriding function Signed_Cap
     (Item : in out Signed_Client)
      return Rose.Capabilities.Capability
   is (Item.Interface_Cap);

end Rose.Interfaces.Signed.Client;
