module Wire exposing (Model, Msg, init, subscriptions, update, view)

{-| The front page's rotating channel: one item at a time, advancing on its own
unless paused, hovered, focused or the visitor prefers reduced motion. Arrows,
dots and swipes move between items.
-}

import Data
import Html exposing (..)
import Html.Attributes exposing (..)
import Html.Events exposing (on, onClick, onMouseEnter, onMouseLeave)
import Json.Decode as D
import Time


{-| How long each item stays up, in milliseconds.
-}
dwell : Float
dwell =
    9000


tick : Float
tick =
    100


type alias Model =
    { index : Int
    , elapsed : Float
    , playing : Bool
    , held : Bool
    , touchX : Maybe Float
    }


type Msg
    = Tick
    | Go Int
    | Step Int
    | Toggle
    | Hold Bool
    | TouchStart Float
    | TouchEnd Float


{-| Visitors who prefer reduced motion start paused.
-}
init : Bool -> Model
init reduceMotion =
    { index = 0, elapsed = 0, playing = not reduceMotion, held = False, touchX = Nothing }


update : Int -> Msg -> Model -> Model
update count msg model =
    let
        go i =
            { model | index = modBy (Basics.max 1 count) i, elapsed = 0 }
    in
    case msg of
        Tick ->
            if model.elapsed + tick >= dwell then
                go (model.index + 1)

            else
                { model | elapsed = model.elapsed + tick }

        Go i ->
            go i

        Step d ->
            go (model.index + d)

        Toggle ->
            { model | playing = not model.playing }

        Hold h ->
            { model | held = h }

        TouchStart x ->
            { model | touchX = Just x }

        TouchEnd x ->
            case model.touchX of
                Just x0 ->
                    if abs (x - x0) < 40 then
                        { model | touchX = Nothing }

                    else
                        let
                            next =
                                go
                                    (if x < x0 then
                                        model.index + 1

                                     else
                                        model.index - 1
                                    )
                        in
                        { next | touchX = Nothing }

                Nothing ->
                    model


subscriptions : Model -> Sub Msg
subscriptions model =
    if model.playing && not model.held then
        Time.every tick (\_ -> Tick)

    else
        Sub.none


{-| Each item takes the next colour from the site's palette.
-}
palette : List String
palette =
    [ "ledger", "consensus", "network", "research", "data-services", "performance", "wallets", "hydra" ]


colourOf : Int -> String
colourOf i =
    palette
        |> List.drop (modBy (List.length palette) i)
        |> List.head
        |> Maybe.withDefault "accent"
        |> (\c -> "--c: var(--" ++ c ++ ")")


pad2 : Int -> String
pad2 n =
    String.padLeft 2 '0' (String.fromInt n)


view : (Msg -> msg) -> Model -> List Data.WireItem -> Html msg
view toMsg model items =
    let
        count =
            List.length items

        current =
            modBy (Basics.max 1 count) model.index

        segment i it =
            let
                fill =
                    if i < current then
                        100

                    else if i == current then
                        model.elapsed / dwell * 100

                    else
                        0
            in
            button
                [ class "wire-seg"
                , type_ "button"
                , onClick (Go i)
                , attribute "aria-label" it.title
                , attribute "aria-current" (if i == current then "true" else "false")
                ]
                [ i_ fill ]

        i_ fill =
            Html.i [ style "width" (String.fromFloat fill ++ "%") ] []
    in
    Html.map toMsg <|
        section
            [ class "wire"
            , attribute "style" (colourOf current)
            , attribute "aria-roledescription" "carousel"
            , attribute "aria-label" "On the wire"
            , onMouseEnter (Hold True)
            , onMouseLeave (Hold False)
            , on "focusin" (D.succeed (Hold True))
            , on "focusout" (D.succeed (Hold False))
            , on "touchstart" (D.map TouchStart touchX)
            , on "touchend" (D.map TouchEnd touchX)
            ]
            [ div [ class "wire-top" ]
                [ span [ class "wire-live" ] [ Html.i [ classList [ ( "pulse", model.playing && not model.held ) ] ] [], text "On the wire" ]
                , span [ class "wire-count" ] [ strong [] [ text (pad2 (current + 1)) ], text (" / " ++ pad2 count) ]
                , div [ class "wire-controls" ]
                    [ button [ class "wire-btn", type_ "button", onClick (Step -1), attribute "aria-label" "Previous item" ] [ text "←" ]
                    , button
                        [ class "wire-btn"
                        , type_ "button"
                        , onClick Toggle
                        , attribute "aria-label" (if model.playing then "Pause" else "Play")
                        ]
                        [ text (if model.playing then "❚❚" else "▶") ]
                    , button [ class "wire-btn", type_ "button", onClick (Step 1), attribute "aria-label" "Next item" ] [ text "→" ]
                    ]
                ]
            , div [ class "wire-segs" ] (List.indexedMap segment items)
            , div [ class "wire-items", attribute "aria-live" (if model.playing then "off" else "polite") ]
                (List.indexedMap (item current count) items)
            ]


item : Int -> Int -> Int -> Data.WireItem -> Html msg
item current count idx it =
    article
        [ classList [ ( "wire-item", True ), ( "active", idx == current ) ]
        , attribute "style" (colourOf idx)
        , attribute "aria-roledescription" "slide"
        , attribute "aria-label" (String.fromInt (idx + 1) ++ " of " ++ String.fromInt count)
        , attribute "aria-hidden" (if idx == current then "false" else "true")
        ]
        [ div [ class "wire-side" ]
            [ span [ class "wire-num", attribute "aria-hidden" "true" ] [ text (pad2 (idx + 1)) ]
            , span [ class "wire-pill" ] [ text it.pill ]
            ]
        , div [ class "wire-body" ]
            [ h3 [] [ text it.title ]
            , p [ class "wire-meta" ] [ text it.meta ]
            , ul [] (List.map (\pt -> li [] [ text pt ]) it.points)
            , case it.link of
                Just l ->
                    a [ class "wire-cta", href l.href, tabindex (if idx == current then 0 else -1) ] [ text l.label, span [ attribute "aria-hidden" "true" ] [ text " →" ] ]

                Nothing ->
                    text ""
            ]
        ]


touchX : D.Decoder Float
touchX =
    D.at [ "changedTouches", "0", "clientX" ] D.float
