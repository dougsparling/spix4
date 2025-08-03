module Pages.Home_ exposing (Model, Msg, page)

import Effect exposing (Effect)
import Html exposing (Html, li)
import Page exposing (Page)
import Route exposing (Route)
import Shared exposing (Model)
import Shared.Msg
import View exposing (View)


type alias Model =
    Shared.Model


init : Shared.Model -> ( Model, Effect Msg )
init sharedModel =
    Debug.log "init called with" sharedModel
        |> (\_ -> ( sharedModel, Effect.none ))


update : Msg -> Model -> ( Model, Effect Msg )
update msg model =
    case msg of
        Receive item ->
            ( model, Effect.none )


view : Model -> View Msg
view model =
    let
        items =
            List.map
                (\event ->
                    case event of
                        Shared.Msg.Line lineData ->
                            li [] [ Html.text lineData.text ]

                        Shared.Msg.Blank ->
                            li [] [ Html.text "" ]
                )
                model.events
    in
    { title = "Work god damn you"
    , body = items
    }


type Msg
    = Receive String


page : Shared.Model -> Route () -> Page Model Msg
page sharedModel _ =
    Debug.log "page called with sharedModel" sharedModel
        |> (\_ ->
                Page.new
                    { init = \_ -> init sharedModel
                    , update = update
                    , view = view
                    , subscriptions = \_ -> Sub.none
                    }
           )
