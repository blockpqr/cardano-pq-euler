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
            [ p [ class "lede" ] [ text "Euler scaffolding starts in January, public testnet forks into Euler by the end of March, the code is complete by the end of September and mainnet forks in November 2027." ]
            , p [ class "muted" ] [ text data.plan.note ]
            ]
        , View.section "Testnet release train"
            [ p [] [ text "Every node release puts the next Euler feature on public testnet and shows it working." ]
            , div [ class "tablebox" ]
                [ table []
                    [ thead [] [ tr [] [ th [] [ text "Release" ], th [] [ text "On testnet by" ], th [] [ text "What it shows" ], th [] [ text "Teams" ], th [] [ text "Evidence" ] ] ]
                    , tbody []
                        (List.map
                            (\r ->
                                tr [ classList [ ( "later", r.status == "later" ) ] ]
                                    [ td [ class "mono" ] [ text r.id ]
                                    , td [ class "nowrap" ] [ text (Maybe.withDefault "later work" (Maybe.map (\m -> "end of " ++ View.endOfMonth m) r.dueMonth)) ]
                                    , td [] [ strong [] [ text r.title ], br [] [], text r.shows ]
                                    , td [] [ View.teamChips data r.teams ]
                                    , td [ class "muted" ] [ text r.evidence ]
                                    ]
                            )
                            data.releases
                        )
                    ]
                ]
            ]
        , View.section "Plan by team"
            [ p [] [ text "Bars run from the earliest start to the earliest finish. Outlined bars are on the critical path; the dashed line is the end-of-September code-complete target." ]
            , div [] (List.map (laneBlock data scheduled) data.plan.lanes)
            ]
        , View.section "Later work"
            [ ul [] (List.map (\i -> li [] [ text i.label, span [ class "muted" ] [ text (" · " ++ i.refs) ] ]) later) ]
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
        div [ class "lane" ]
            [ h3 [] [ text lane.name, span [ class "muted" ] [ text (" · " ++ lane.summary) ] ]
            , gantt data mine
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
