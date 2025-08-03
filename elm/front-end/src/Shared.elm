port module Shared exposing
    ( Flags, decoder
    , Model, Msg
    , init, update, subscriptions
    )

{-|

@docs Flags, decoder
@docs Model, Msg
@docs init, update, subscriptions

-}

import Debug
import Effect exposing (Effect)
import Json.Decode
import Route exposing (Route)
import Route.Path
import Shared.Model
import Shared.Msg exposing (..)



-- FLAGS


type alias Flags =
    {}


decoder : Json.Decode.Decoder Flags
decoder =
    Json.Decode.succeed {}



-- INIT


type alias Model =
    Shared.Model.Model


init : Result Json.Decode.Error Flags -> Route () -> ( Model, Effect Msg )
init flagsResult route =
    ( { events = [] }
    , Effect.none
    )



-- UPDATE


type alias Msg =
    Shared.Msg.Msg


update : Route () -> Msg -> Model -> ( Model, Effect Msg )
update route msg model =
    case msg of
        Shared.Msg.NoOp ->
            ( model
            , Effect.none
            )

        -- Handle event types by adding them to the events list
        Shared.Msg.Event event ->
            ( { model | events = model.events ++ [ event ] }
            , Effect.none
            )



-- PORTS
-- TODO: elm-land says put all ports in Effect.elm, but I need it to update
-- the shared model. so which is it?


port incoming : (String -> msg) -> Sub msg


decodeLineData : Json.Decode.Decoder LineData
decodeLineData =
    Json.Decode.map2 LineData
        (Json.Decode.field "text" Json.Decode.string)
        (Json.Decode.field "color" Json.Decode.string)


decodeEventType : Json.Decode.Decoder EventType
decodeEventType =
    Json.Decode.field "type" Json.Decode.string
        |> Json.Decode.andThen
            (\type_ ->
                case type_ of
                    "line" ->
                        Json.Decode.field "data" decodeLineData
                            |> Json.Decode.map Line

                    _ ->
                        Json.Decode.fail ("Unknown event type: " ++ type_)
            )



-- SUBSCRIPTIONS


subscriptions : Route () -> Model -> Sub Msg
subscriptions route model =
    incoming
        (\str ->
            case Json.Decode.decodeString decodeEventType str of
                Ok event ->
                    Event event

                Err err ->
                    Debug.log "Failed to decode event" err
                        |> (\_ -> NoOp)
        )
