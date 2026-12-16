module View exposing
    ( coverageBadge
    , endOfMonth
    , heatClass
    , impactPill
    , monthSpan
    , ownerMark
    , pageHeader
    , releaseChip
    , section
    , startOfMonth
    , taskTable
    , teamChip
    , teamChips
    , workstreamChip
    , workstreamChips
    )

{-| Shared view helpers.
-}

import Data exposing (Data, Ownership(..), WorkTask)
import Html exposing (..)
import Html.Attributes exposing (..)
import Route


monthNames : List String
monthNames =
    [ "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" ]


calendar : Int -> String
calendar index =
    let
        name =
            monthNames |> List.drop (modBy 12 index) |> List.head |> Maybe.withDefault "?"
    in
    name ++ " " ++ String.fromInt (2027 + (index // 12))


{-| Month offsets count from 1 January 2027. `startOfMonth 3.5` is "Apr 2027".
-}
startOfMonth : Float -> String
startOfMonth m =
    calendar (floor m)


{-| The calendar month in which an offset ends: 9 means "end of Sep 2027".
-}
endOfMonth : Float -> String
endOfMonth m =
    calendar (Basics.max 0 (ceiling m - 1))


monthSpan : Maybe Float -> Maybe Float -> String
monthSpan start end =
    case ( start, end ) of
        ( Just s, Just e ) ->
            if e <= s then
                endOfMonth e

            else if startOfMonth s == endOfMonth e then
                startOfMonth s

            else
                startOfMonth s ++ " – " ++ endOfMonth e

        _ ->
            "later work"


pageHeader : String -> String -> List (Html msg) -> Html msg
pageHeader eyebrow title lede =
    header [ class "page-header" ]
        (span [ class "eyebrow" ] [ text eyebrow ]
            :: h1 [] [ text title ]
            :: lede
        )


section : String -> List (Html msg) -> Html msg
section title body =
    Html.section [ class "block" ] (h2 [] [ text title ] :: body)


teamChip : Data -> String -> Html msg
teamChip data id =
    case Data.teamById data id of
        Just t ->
            a [ class ("chip team-" ++ t.id), Route.href (Route.Team t.id) ] [ span [ class "dot" ] [], text t.name ]

        Nothing ->
            span [ class "chip" ] [ text id ]


teamChips : Data -> List String -> Html msg
teamChips data ids =
    div [ class "chips" ] (List.map (teamChip data) ids)


workstreamChip : Data -> String -> Html msg
workstreamChip data id =
    case Data.workstreamById data id of
        Just ws ->
            a [ class "chip", Route.href (Route.Workstream ws.id Nothing), title ws.summary ] [ span [ class "mono" ] [ text ws.id ], text ws.name ]

        Nothing ->
            span [ class "chip" ] [ text id ]


workstreamChips : Data -> List String -> Html msg
workstreamChips data ids =
    div [ class "chips" ] (List.map (workstreamChip data) ids)


releaseChip : Data -> String -> Html msg
releaseChip data id =
    case Data.releaseById data id of
        Just r ->
            a [ class "chip release", Route.href Route.Plan, title r.shows ]
                [ span [ class "mono" ] [ text r.id ]
                , text (r.title ++ Maybe.withDefault " · later" (Maybe.map (\m -> " · " ++ endOfMonth m) r.dueMonth))
                ]

        Nothing ->
            span [ class "chip" ] [ text id ]


impactPill : String -> Html msg
impactPill impact =
    span [ class ("pill impact-" ++ String.toLower impact) ] [ text impact ]


coverageBadge : String -> Html msg
coverageBadge coverage =
    let
        label =
            case coverage of
                "covered" ->
                    "Covered"

                "partial" ->
                    "Partly covered"

                "ecosystem" ->
                    "Mostly ecosystem"

                other ->
                    other
    in
    span [ class ("pill coverage-" ++ coverage) ] [ text label ]


ownerMark : Maybe Ownership -> Html msg
ownerMark role =
    case role of
        Just Primary ->
            span [ class "own own-primary", title "Primary owner" ] []

        Just Contributes ->
            span [ class "own own-contributes", title "Contributes" ] []

        Nothing ->
            text ""


heatClass : Int -> String
heatClass n =
    "heat-"
        ++ String.fromInt
            (if n == 0 then
                0

             else if n <= 1 then
                1

             else if n <= 3 then
                2

             else if n <= 5 then
                3

             else if n <= 8 then
                4

             else
                5
            )


sourceLabel : String -> String
sourceLabel s =
    case s of
        "workbook" ->
            "Workbook"

        "delivery-plan" ->
            "Delivery plan"

        _ ->
            "Euler plan"


taskTable : Data -> Bool -> List WorkTask -> Html msg
taskTable data showWorkstream tasks =
    if List.isEmpty tasks then
        p [ class "muted" ] [ text "No tasks match." ]

    else
        div [ class "tablebox" ]
            [ table [ class "tasks" ]
                [ thead []
                    [ tr []
                        (List.concat
                            [ [ th [] [ text "Task" ], th [] [ text "What" ] ]
                            , if showWorkstream then
                                [ th [] [ text "Workstream" ] ]

                              else
                                []
                            , [ th [] [ text "When" ], th [] [ text "Done when" ], th [] [ text "Source" ] ]
                            ]
                        )
                    ]
                , tbody []
                    (List.map
                        (\t ->
                            tr []
                                (List.concat
                                    [ [ td [ class "mono nowrap" ] [ text t.id ]
                                      , td [] [ text t.title ]
                                      ]
                                    , if showWorkstream then
                                        [ td [] [ workstreamChip data t.workstream ] ]

                                      else
                                        []
                                    , [ td [ class "nowrap" ] [ text (Data.windowById data t.window |> Maybe.map .label |> Maybe.withDefault "") ]
                                      , td [ class "muted" ] [ text t.evidence ]
                                      , td [ class "muted nowrap" ] [ text (sourceLabel t.source) ]
                                      ]
                                    ]
                                )
                        )
                        tasks
                    )
                ]
            ]
