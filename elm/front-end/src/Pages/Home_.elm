module Pages.Home_ exposing (Model, Msg, page)

-- import Shared.Msg

import Effect exposing (Effect, receiveEventType)
import Html exposing (div, li, ul)
import Html.Attributes exposing (class, id, placeholder, style, value)
import Html.Events exposing (onClick, onInput)
import Page exposing (Page)
import Route exposing (Route)
import Shared exposing (Model, Msg)
import Shared.Msg exposing (EventType(..))
import View exposing (View)



-- Invariants:
-- 1. if running = false, the last item in display requires user intervention, and new events are queued
-- 2. if running = true, queued should be empty


type alias Model =
    { display : List EventType, queued : List EventType, running : Bool, prompt : String }


init : Shared.Model -> ( Model, Effect Msg )
init sharedModel =
    Debug.log "init called with" sharedModel
        |> (\_ ->
                ( { display = []
                  , queued = []
                  , running = True
                  , prompt = ""
                  }
                , Effect.none
                )
           )


update : Msg -> Model -> ( Model, Effect Msg )
update msg model =
    case msg of
        Receive event ->
            ( processEvent model event, Effect.none )

        UpdatePrompt text ->
            ( { model | prompt = text }, Effect.none )

        Choose choice ->
            ( popAndRun model, Effect.wsSendLine choice )

        CommitPrompt ->
            ( popAndRun { model | prompt = "" }, Effect.wsSendLine model.prompt )

        Continue ->
            ( popAndRun model, Effect.none )


popAndRun : Model -> Model
popAndRun model =
    let
        popped =
            List.take (List.length model.display - 1) model.display
    in
    resume
        { model
            | display = popped
            , running = True
        }



-- resumes running by processing queued events until either paused again or empty


resume : Model -> Model
resume model =
    if not model.running || List.isEmpty model.queued then
        model

    else
        let
            head =
                List.head model.queued

            rest =
                List.drop 1 model.queued
        in
        resume (processEvent { model | queued = rest } (Maybe.withDefault Unsupported head))


processEvent : Model -> EventType -> Model
processEvent model event =
    if model.running then
        case event of
            Choices _ ->
                { model | display = model.display ++ [ event ], running = False }

            Prompt _ ->
                { model | display = model.display ++ [ event ], running = False }

            Pause ->
                { model | display = model.display ++ [ event ], running = False }

            Blank ->
                { model | display = [] }

            _ ->
                { model | display = model.display ++ [ event ] }

    else
        { model | queued = model.queued ++ [ event ] }


view : Model -> View Msg
view model =
    { title = "Legend of the Evil Spix 4"
    , body =
        [ div [ id "messages" ]
            [ ul [ class "message" ] (List.filterMap (renderEvent model.prompt) model.display)
            ]
        ]
    }


renderEvent : String -> EventType -> Maybe (Html.Html Msg)
renderEvent text event =
    case event of
        Shared.Msg.Line lineData ->
            let
                clazz =
                    case lineData.color of
                        Just "secondary" ->
                            "line-secondary"

                        _ ->
                            "line-primary"
            in
            Just (div [ class clazz ] [ Html.text lineData.text ])

        Shared.Msg.Choices choices ->
            Just
                (div [ class "choice-container" ]
                    (List.map
                        (\choice ->
                            Html.button
                                [ class "choice-button"
                                , onClick (Choose choice.key)
                                ]
                                [ Html.text choice.text ]
                        )
                        choices
                    )
                )

        Shared.Msg.Dialogue dialogue ->
            Just
                (div
                    [ class
                        (if dialogue.name == "You" then
                            "dialogue-container you"

                         else
                            "dialogue-container"
                        )
                    ]
                    [ div [ class "dialogue-bubble" ]
                        [ div [ class "dialogue-name" ] [ Html.text dialogue.name ]
                        , div [ class "dialogue-text" ] [ Html.text dialogue.text ]
                        ]
                    ]
                )

        Shared.Msg.Prompt prompt ->
            Just
                (div [ class "prompt-container" ]
                    [ Html.input
                        [ class "prompt-input"
                        , value text
                        , onInput UpdatePrompt
                        , placeholder prompt.label
                        ]
                        []
                    , Html.button
                        [ class "choice-button", onClick CommitPrompt ]
                        [ Html.text "Done" ]
                    ]
                )

        Shared.Msg.Blank ->
            Nothing

        Shared.Msg.Pause ->
            Just
                (div []
                    [ Html.button
                        [ class "choice-button", onClick Continue ]
                        [ Html.text "Continue" ]
                    ]
                )

        Shared.Msg.Unsupported ->
            Nothing


type Msg
    = Receive EventType
    | Choose String
    | UpdatePrompt String
    | CommitPrompt
    | Continue


page : Shared.Model -> Route () -> Page Model Msg
page sharedModel _ =
    Page.new
        { init = \_ -> init sharedModel
        , update = update
        , view = view
        , subscriptions = \_ -> Sub.map Receive receiveEventType
        }
