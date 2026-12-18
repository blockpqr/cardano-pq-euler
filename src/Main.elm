module Main exposing (main)

import Browser
import Browser.Navigation as Nav
import Data exposing (Data)
import Html exposing (..)
import Html.Attributes exposing (..)
import Http
import Page.Design
import Page.Heatmap
import Page.Overview
import Page.Budget
import Page.Plan
import Page.Strategy
import Page.Team
import Page.Work
import Page.Workstream
import Route exposing (Route)
import Url exposing (Url)
import Wire


type alias Model =
    { key : Nav.Key
    , route : Route
    , data : Status
    , workFilters : Page.Work.Filters
    , wire : Wire.Model
    }


type Status
    = Loading
    | Failed String
    | Loaded Data


type Msg
    = UrlRequested Browser.UrlRequest
    | UrlChanged Url
    | GotData (Result Http.Error Data)
    | SetTeam String
    | SetWindow String
    | SetQuery String
    | WireMsg Wire.Msg


{-| Set by index.html from the visitor's reduced-motion preference.
-}
type alias Flags =
    { reduceMotion : Bool }


main : Program Flags Model Msg
main =
    Browser.application
        { init = init
        , update = update
        , view = view
        , subscriptions = subscriptions
        , onUrlRequest = UrlRequested
        , onUrlChange = UrlChanged
        }


init : Flags -> Url -> Nav.Key -> ( Model, Cmd Msg )
init flags url key =
    ( { key = key, route = Route.fromUrl url, data = Loading, workFilters = Page.Work.emptyFilters, wire = Wire.init flags.reduceMotion }
    , Data.load GotData
    )


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    let
        filters =
            model.workFilters
    in
    case msg of
        UrlRequested (Browser.Internal url) ->
            ( model, Nav.pushUrl model.key (Url.toString url) )

        UrlRequested (Browser.External href) ->
            ( model, Nav.load href )

        UrlChanged url ->
            ( { model | route = Route.fromUrl url }, Cmd.none )

        GotData (Ok data) ->
            ( { model | data = Loaded data }, Cmd.none )

        GotData (Err err) ->
            ( { model | data = Failed (httpError err) }, Cmd.none )

        SetTeam t ->
            ( { model | workFilters = { filters | team = t } }, Cmd.none )

        SetWindow w ->
            ( { model | workFilters = { filters | window = w } }, Cmd.none )

        SetQuery q ->
            ( { model | workFilters = { filters | query = q } }, Cmd.none )

        WireMsg m ->
            let
                count =
                    case model.data of
                        Loaded data ->
                            List.length data.meta.wire

                        _ ->
                            1
            in
            ( { model | wire = Wire.update count m model.wire }, Cmd.none )


{-| The channel only ticks while the overview is showing.
-}
subscriptions : Model -> Sub Msg
subscriptions model =
    case ( model.route, model.data ) of
        ( Route.Overview, Loaded _ ) ->
            Sub.map WireMsg (Wire.subscriptions model.wire)

        _ ->
            Sub.none


httpError : Http.Error -> String
httpError err =
    case err of
        Http.BadBody b ->
            "The planning data didn't decode: " ++ b

        Http.BadStatus s ->
            "The planning data couldn't be loaded (HTTP " ++ String.fromInt s ++ ")."

        Http.NetworkError ->
            "The planning data couldn't be loaded. Check your connection and reload."

        Http.Timeout ->
            "Loading the planning data timed out. Reload to try again."

        Http.BadUrl u ->
            "Bad data URL: " ++ u



-- VIEW


view : Model -> Browser.Document Msg
view model =
    { title = pageTitle model.route ++ "Cardano Post-Quantum Readiness"
    , body =
        [ nav [ class "topnav" ]
            [ a [ class "brand", Route.href Route.Overview ] [ span [ class "mark" ] [], text "Cardano PQ" ]
            , div [ class "links" ]
                [ navLink model.route Route.Work "Book of work"
                , navLink model.route Route.Heatmap "Heat map"
                , navLink model.route Route.Plan "Plan"
                , navLink model.route Route.Design "Design"
                , navLink model.route Route.Strategy "Strategy 2030"
                , case model.data of
                    Loaded { proposal } ->
                        if proposal /= Nothing then
                            navLink model.route Route.Budget "Budget"

                        else
                            text ""

                    _ ->
                        text ""
                ]
            ]
        , main_ [ class "wrap" ]
            [ case model.data of
                Loading ->
                    p [ class "muted" ] [ text "Loading the plan…" ]

                Failed e ->
                    p [ class "error" ] [ text e ]

                Loaded data ->
                    page model data
            ]
        ]
    }


page : Model -> Data -> Html Msg
page model data =
    case model.route of
        Route.Overview ->
            Page.Overview.view (Wire.view WireMsg model.wire data.meta.wire) data

        Route.Work ->
            Page.Work.view { onTeam = SetTeam, onWindow = SetWindow, onQuery = SetQuery } model.workFilters data

        Route.Heatmap ->
            Page.Heatmap.view data

        Route.Team id ->
            Page.Team.view data id

        Route.Workstream id w ->
            Page.Workstream.view data id w

        Route.Plan ->
            Page.Plan.view data

        Route.Design ->
            Page.Design.view data

        Route.Strategy ->
            Page.Strategy.view data

        Route.Budget ->
            Page.Budget.view data

        Route.NotFound ->
            p [] [ text "That page doesn't exist. ", a [ Route.href Route.Overview ] [ text "Go to the overview." ] ]


navLink : Route -> Route -> String -> Html msg
navLink current target label =
    let
        active =
            case ( current, target ) of
                ( Route.Team _, Route.Heatmap ) ->
                    True

                ( Route.Workstream _ _, Route.Heatmap ) ->
                    True

                _ ->
                    current == target
    in
    a [ Route.href target, classList [ ( "active", active ) ] ] [ text label ]


pageTitle : Route -> String
pageTitle route =
    case route of
        Route.Work ->
            "Book of work · "

        Route.Heatmap ->
            "Heat map · "

        Route.Team t ->
            t ++ " · "

        Route.Workstream w _ ->
            w ++ " · "

        Route.Plan ->
            "Plan · "

        Route.Budget ->
            "Budget · "

        Route.Design ->
            "Design · "

        Route.Strategy ->
            "Strategy 2030 · "

        _ ->
            ""
