module Page.Plan exposing (gantt, view)

import Data exposing (Data, PlanItem)
import Html exposing (..)
import Html.Attributes exposing (..)
import View


{-| The gantt axis runs from January 2027 to February 2028.
-}
axisMonths : Float
axisMonths =
    14


pct : Float -> String
pct m =
    String.fromFloat (clamp 0 100 (m / axisMonths * 100)) ++ "%"


view : Data -> Html msg
view data =
    let
        scheduled =
            List.filter (\i -> not i.laterWork) data.plan.items

        later =
            List.filter .laterWork data.plan.items
    in
    div []
        [ View.pageHeader "Plan"
            "2027 delivery plan"
            [ p [ class "lede" ] [ text "Euler scaffolding starts in January, public testnet forks into Euler by the end of March, the code is complete by the end of August (target end of September) and mainnet forks in November 2027." ]
            , p [ class "muted" ] [ text data.plan.note ]
            ]
        , Html.section [ class "block" ]
            [ div [ class "section-head" ]
                [ span [ class "kicker" ] [ text "Release train" ]
                , h2 [] [ text "Every release puts the next feature on public testnet." ]
                ]
            , ol [ class "train" ] (List.map (releaseCard data) data.releases)
            ]
        , Html.section [ class "block" ]
            [ div [ class "section-head" ]
                [ span [ class "kicker" ] [ text "Plan by team" ]
                , h2 [] [ text "Who does what, month by month." ]
                , div [ class "gantt-legend" ]
                    [ span [] [ Html.i [ class "lg-bar" ] [], text "Planned work" ]
                    , span [] [ Html.i [ class "lg-bar crit" ] [], text "Critical path" ]
                    , span [] [ Html.i [ class "lg-ms" ] [], text "Milestone" ]
                    , span [] [ Html.i [ class "lg-target" ] [], text "Code-complete target" ]
                    ]
                ]
            , div [ class "lanes" ] (List.map (laneBlock data scheduled) data.plan.lanes)
            ]
        , Html.section [ class "block" ]
            [ div [ class "section-head" ]
                [ span [ class "kicker" ] [ text "Later work" ]
                , h2 [] [ text "After the Euler fork." ]
                ]
            , ul [ class "later-list" ] (List.map (\i -> li [] [ strong [] [ text i.label ], span [ class "mono" ] [ text i.refs ] ]) later)
            ]
        ]


laneBlock : Data -> List PlanItem -> Data.Lane -> Html msg
laneBlock data items lane =
    let
        mine =
            List.filter (\i -> i.lane == lane.id) items
    in
    if List.isEmpty mine then
        text ""

    else
        div [ class "lane", attribute "style" ("--c: var(--" ++ lane.id ++ ", var(--accent))") ]
            [ div [ class "lane-head" ]
                [ span [ class "lane-dot" ] []
                , h3 [] [ text lane.name ]
                , span [ class "lane-sum" ] [ text lane.summary ]
                , span [ class "lane-n" ] [ text (String.fromInt (List.length mine) ++ " items") ]
                ]
            , gantt data mine
            ]


{-| A release as a card, coloured by the 2027 window it lands in.
-}
releaseCard : Data -> Data.Release -> Html msg
releaseCard data r =
    let
        window =
            case r.dueMonth of
                Just m ->
                    (ceiling m - 1) // 3

                Nothing ->
                    4
    in
    li [ classList [ ( "train-card w" ++ String.fromInt window, True ), ( "later", r.status == "later" ) ] ]
        [ div [ class "train-top" ]
            [ span [ class "train-id" ] [ text r.id ]
            , span [ class "train-when" ] [ text (Maybe.withDefault "Later work" (Maybe.map (\m -> "End of " ++ View.endOfMonth m) r.dueMonth)) ]
            ]
        , h3 [] [ text r.title ]
        , p [] [ text r.shows ]
        , View.teamChips data r.teams
        , p [ class "train-ev" ] [ span [] [ text "Evidence" ], text r.evidence ]
        ]


{-| A compact gantt of plan items on a January 2027 – February 2028 axis.
-}
gantt : Data -> List PlanItem -> Html msg
gantt data items =
    let
        sorted =
            List.sortBy (\i -> Maybe.withDefault 99 i.startMonth) items
    in
    div [ class "gantt" ]
        (div [ class "gantt-axis" ]
            (span [ class "gantt-label" ] []
                :: [ div [ class "gantt-track" ]
                        (List.map
                                (\m -> span [ class "tick", style "left" (pct (toFloat m)) ] [ text (View.startOfMonth (toFloat m) |> String.left 3) ])
                                (List.range 0 13)
                        )
                   ]
            )
            :: List.map (ganttRow data) sorted
        )


ganttRow : Data -> PlanItem -> Html msg
ganttRow data item =
    let
        marks =
            case ( item.startMonth, item.endMonth ) of
                ( Just s, Just e ) ->
                    if item.durationMonths == 0 then
                        [ span [ classList [ ( "ms", True ), ( "crit", item.critical ) ], style "left" (pct e), title (item.label ++ " · " ++ View.endOfMonth e) ] [] ]

                    else
                        [ span
                            [ classList [ ( "bar", True ), ( "crit", item.critical ) ]
                            , style "left" (pct s)
                            , style "width" (pct (Basics.max 0.2 (e - s)))
                            , title (item.label ++ " · " ++ View.monthSpan item.startMonth item.endMonth ++ floatText item)
                            ]
                            []
                        ]

                _ ->
                    [ span [ class "muted small" ] [ text "later work" ] ]
    in
    div [ class "gantt-row" ]
        [ span [ class "gantt-label", title item.refs ] [ text item.label ]
        , div [ class "gantt-track" ] (span [ class "target", style "left" (pct data.plan.codeCompleteTargetMonth) ] [] :: marks)
        , span [ class "gantt-when muted" ] [ text (View.monthSpan item.startMonth item.endMonth) ]
        ]


floatText : PlanItem -> String
floatText item =
    case item.floatMonths of
        Just f ->
            if item.critical then
                " · critical path"

            else
                " · " ++ String.fromFloat f ++ " months of float"

        Nothing ->
            ""
