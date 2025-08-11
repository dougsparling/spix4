port module Effect exposing
    ( Effect
    , none, batch
    , sendCmd, sendMsg
    , pushRoute, replaceRoute
    , pushRoutePath, replaceRoutePath
    , loadExternalUrl, back
    , map, toCmd
    , receiveEventType, wsSendLine
    )

{-|

@docs Effect

@docs none, batch
@docs sendCmd, sendMsg

@docs pushRoute, replaceRoute
@docs pushRoutePath, replaceRoutePath
@docs loadExternalUrl, back

@docs map, toCmd

-}

import Browser.Navigation
import Debug
import Dict exposing (Dict)
import Json.Decode
import Json.Encode
import Route exposing (Route)
import Route.Path
import Shared.Model
import Shared.Msg
import Task
import Url exposing (Url)


type Effect msg
    = -- BASICS
      None
    | Batch (List (Effect msg))
    | SendCmd (Cmd msg)
      -- ROUTING
    | PushUrl String
    | ReplaceUrl String
    | LoadExternalUrl String
    | Back
      -- SHARED
    | SendSharedMsg Shared.Msg.Msg
      -- CUSTOM
    | SendMessageToJavaScript { tag : String, data : Json.Encode.Value }



-- BASICS


{-| Don't send any effect.
-}
none : Effect msg
none =
    None


{-| Send multiple effects at once.
-}
batch : List (Effect msg) -> Effect msg
batch =
    Batch


{-| Send a normal `Cmd msg` as an effect, something like `Http.get` or `Random.generate`.
-}
sendCmd : Cmd msg -> Effect msg
sendCmd =
    SendCmd


{-| Send a message as an effect. Useful when emitting events from UI components.
-}
sendMsg : msg -> Effect msg
sendMsg msg =
    Task.succeed msg
        |> Task.perform identity
        |> SendCmd



-- PORTS


port incoming : (String -> msg) -> Sub msg


receiveEventType : Sub Shared.Msg.EventType
receiveEventType =
    incoming
        (\str ->
            case Json.Decode.decodeString decodeEventType str of
                Ok event ->
                    event

                Err err ->
                    Debug.log "Failed to decode event" err
                        |> (\_ -> Shared.Msg.Unsupported)
        )


decodeEventType : Json.Decode.Decoder Shared.Msg.EventType
decodeEventType =
    Json.Decode.field "type" Json.Decode.string
        |> Json.Decode.andThen
            (\type_ ->
                case type_ of
                    "line" ->
                        Json.Decode.field "data" decodeLineData
                            |> Json.Decode.map Shared.Msg.Line

                    "choices" ->
                        Json.Decode.field "data" decodeChoiceData
                            |> Json.Decode.map Shared.Msg.Choices

                    "dialogue" ->
                        Json.Decode.field "data" decodeDialogueData
                            |> Json.Decode.map Shared.Msg.Dialogue

                    "prompt" ->
                        Json.Decode.field "data" decodePromptData
                            |> Json.Decode.map Shared.Msg.Prompt

                    "pause" ->
                        Json.Decode.succeed Shared.Msg.Pause

                    "blank" ->
                        Json.Decode.succeed Shared.Msg.Blank

                    _ ->
                        Json.Decode.fail ("Unknown event type: " ++ type_)
            )


decodeLineData : Json.Decode.Decoder Shared.Msg.LineData
decodeLineData =
    Json.Decode.map2 Shared.Msg.LineData
        (Json.Decode.field "text" Json.Decode.string)
        (Json.Decode.field "color" (Json.Decode.nullable Json.Decode.string))


decodeChoiceData : Json.Decode.Decoder Shared.Msg.ChoiceData
decodeChoiceData =
    Json.Decode.field "choices" (Json.Decode.list decodeChoice)


decodeDialogueData : Json.Decode.Decoder Shared.Msg.DialogueData
decodeDialogueData =
    Json.Decode.map2 Shared.Msg.DialogueData
        (Json.Decode.field "name" Json.Decode.string)
        (Json.Decode.field "text" Json.Decode.string)


decodePromptData : Json.Decode.Decoder Shared.Msg.PromptData
decodePromptData =
    Json.Decode.map Shared.Msg.PromptData
        (Json.Decode.field "label" Json.Decode.string)


decodeChoice : Json.Decode.Decoder Shared.Msg.Choice
decodeChoice =
    Json.Decode.map2 Shared.Msg.Choice
        (Json.Decode.field "key" Json.Decode.string)
        (Json.Decode.field "text" Json.Decode.string)



-- ROUTING


{-| Set the new route, and make the back button go back to the current route.
-}
pushRoute :
    { path : Route.Path.Path
    , query : Dict String String
    , hash : Maybe String
    }
    -> Effect msg
pushRoute route =
    PushUrl (Route.toString route)


{-| Same as `Effect.pushRoute`, but without `query` or `hash` support
-}
pushRoutePath : Route.Path.Path -> Effect msg
pushRoutePath path =
    PushUrl (Route.Path.toString path)


{-| Set the new route, but replace the previous one, so clicking the back
button **won't** go back to the previous route.
-}
replaceRoute :
    { path : Route.Path.Path
    , query : Dict String String
    , hash : Maybe String
    }
    -> Effect msg
replaceRoute route =
    ReplaceUrl (Route.toString route)


{-| Same as `Effect.replaceRoute`, but without `query` or `hash` support
-}
replaceRoutePath : Route.Path.Path -> Effect msg
replaceRoutePath path =
    ReplaceUrl (Route.Path.toString path)


{-| Redirect users to a new URL, somewhere external to your web application.
-}
loadExternalUrl : String -> Effect msg
loadExternalUrl =
    LoadExternalUrl


{-| Navigate back one page
-}
back : Effect msg
back =
    Back


port outgoing : { tag : String, data : Json.Encode.Value } -> Cmd msg


wsSendLine : String -> Effect msg
wsSendLine line =
    SendMessageToJavaScript
        { tag = "wsSendLine"
        , data = Json.Encode.string line
        }



-- INTERNALS


{-| Elm Land depends on this function to connect pages and layouts
together into the overall app.
-}
map : (msg1 -> msg2) -> Effect msg1 -> Effect msg2
map fn effect =
    case effect of
        None ->
            None

        Batch list ->
            Batch (List.map (map fn) list)

        SendCmd cmd ->
            SendCmd (Cmd.map fn cmd)

        PushUrl url ->
            PushUrl url

        ReplaceUrl url ->
            ReplaceUrl url

        Back ->
            Back

        LoadExternalUrl url ->
            LoadExternalUrl url

        SendSharedMsg sharedMsg ->
            SendSharedMsg sharedMsg

        SendMessageToJavaScript message ->
            SendMessageToJavaScript message


{-| Elm Land depends on this function to perform your effects.
-}
toCmd :
    { key : Browser.Navigation.Key
    , url : Url
    , shared : Shared.Model.Model
    , fromSharedMsg : Shared.Msg.Msg -> msg
    , batch : List msg -> msg
    , toCmd : msg -> Cmd msg
    }
    -> Effect msg
    -> Cmd msg
toCmd options effect =
    case effect of
        None ->
            Cmd.none

        Batch list ->
            Cmd.batch (List.map (toCmd options) list)

        SendCmd cmd ->
            cmd

        PushUrl url ->
            Browser.Navigation.pushUrl options.key url

        ReplaceUrl url ->
            Browser.Navigation.replaceUrl options.key url

        Back ->
            Browser.Navigation.back options.key 1

        LoadExternalUrl url ->
            Browser.Navigation.load url

        SendSharedMsg sharedMsg ->
            Task.succeed sharedMsg
                |> Task.perform options.fromSharedMsg

        SendMessageToJavaScript message ->
            outgoing message
