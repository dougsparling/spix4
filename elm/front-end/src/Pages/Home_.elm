module Pages.Home_ exposing (Model, Msg, page)

-- import Browser

import Effect exposing (Effect)
import Html exposing (Html, ul)
import Page exposing (Page)
import Route exposing (Route)
import Shared
import View exposing (View)



-- import Route
-- import View exposing (View)
-- main = Browser.sandbox { init = init, update = update, view = view }


type alias Model =
    List String


init : () -> ( Model, Effect Msg )
init =
    \_ ->
        ( [ "awaiting" ], Effect.none )


update : Msg -> Model -> ( Model, Effect Msg )
update msg model =
    case msg of
        -- TODO
        Receive item ->
            ( model ++ [ item ], Effect.none )


view : Model -> View Msg
view model =
    let
        items =
            List.map (\item -> Html.li [] [ Html.text item ]) model

        -- [ Html.text "test" ]
    in
    { title = "Work god damn you"
    , body = items
    }


type Msg
    = Receive String


page : Shared.Model -> Route () -> Page Model Msg
page _ _ =
    Page.new
        { init = init
        , update = update
        , view = view
        , subscriptions = \_ -> Sub.none
        }
