module Pages.Home_ exposing (Model, Msg, page)

-- import Shared.Msg

import Effect exposing (Effect, receiveEventType)
import Html exposing (li)
import Html.Attributes exposing (style, value)
import Html.Events exposing (onClick, onInput)
import Page exposing (Page)
import Route exposing (Route)
import Shared exposing (Model)
import Shared.Msg exposing (EventType(..))
import View exposing (View)


type alias Model =
    { events : List EventType, prompt : String }


init : Shared.Model -> ( Model, Effect Msg )
init sharedModel =
    Debug.log "init called with" sharedModel
        |> (\_ -> ( Model [] "", Effect.none ))


update : Msg -> Model -> ( Model, Effect Msg )
update msg model =
    case msg of
        Receive item ->
            ( { model | events = model.events ++ [ item ] }, Effect.none )

        Choose choice ->
            ( { model | events = commitChoice model.events choice }, Effect.wsSendLine choice )

        UpdatePrompt text ->
            ( { model | prompt = text }, Effect.none )

        CommitPrompt ->
            case model.prompt of
                -- ignore commit on empty input
                "" ->
                    ( model, Effect.none )

                _ ->
                    ( { model | events = commitPrompt model.events model.prompt, prompt = "" }, Effect.wsSendLine model.prompt )

        Continue ->
            ( { model
                | events =
                    List.filter
                        (\e ->
                            case e of
                                Pause ->
                                    False

                                _ ->
                                    True
                        )
                        model.events
              }
            , Effect.none
            )


commitChoice : List EventType -> String -> List EventType
commitChoice before choice =
    List.map
        (\event ->
            case event of
                Shared.Msg.Choices choices ->
                    Line
                        { text =
                            List.foldl
                                (\c acc ->
                                    if c.key == choice then
                                        c.text

                                    else
                                        acc
                                )
                                ""
                                choices
                        , color = Just "secondary"
                        }

                _ ->
                    event
        )
        before


commitPrompt : List EventType -> String -> List EventType
commitPrompt before text =
    List.map
        (\event ->
            case event of
                Shared.Msg.Prompt prompt ->
                    Line
                        { text = prompt.label ++ ": " ++ text
                        , color = Just "secondary"
                        }

                _ ->
                    event
        )
        before


view : Model -> View Msg
view model =
    let
        items =
            List.map
                (\event ->
                    case event of
                        Shared.Msg.Line lineData ->
                            let
                                rgb =
                                    case lineData.color of
                                        Just "secondary" ->
                                            "#666"

                                        _ ->
                                            "#000"
                            in
                            li [ style "color" rgb ] [ Html.text lineData.text ]

                        Shared.Msg.Choices choices ->
                            li [] (List.map (\choice -> Html.button [ onClick (Choose choice.key) ] [ Html.text choice.text ]) choices)

                        Shared.Msg.Dialogue dialogue ->
                            li [] [ Html.text ("" ++ dialogue.name ++ ": " ++ dialogue.text) ]

                        Shared.Msg.Prompt prompt ->
                            li []
                                [ Html.text (prompt.label ++ ": ")
                                , Html.input [ value model.prompt, onInput UpdatePrompt ] []
                                , Html.button
                                    [ onClick CommitPrompt ]
                                    [ Html.text "Done" ]
                                ]

                        Shared.Msg.Blank ->
                            -- TODO: need to clear the screen, maybe handle in model update
                            li [] [ Html.text "" ]

                        Shared.Msg.Pause ->
                            li []
                                [ Html.button
                                    [ onClick Continue ]
                                    [ Html.text "Continue" ]
                                ]

                        Shared.Msg.Unsupported ->
                            li [] [ Html.text "TODO: unsupported" ]
                )
                model.events
    in
    { title = "Legend of the Evil Spix 4"
    , body = items
    }


type Msg
    = Receive EventType
    | Choose String
    | UpdatePrompt String
    | CommitPrompt
    | Continue


page : Shared.Model -> Route () -> Page Model Msg
page sharedModel _ =
    Debug.log "page called with sharedModel" sharedModel
        |> (\_ ->
                Page.new
                    { init = \_ -> init sharedModel
                    , update = update
                    , view = view
                    , subscriptions = \_ -> Sub.map Receive receiveEventType
                    }
           )
