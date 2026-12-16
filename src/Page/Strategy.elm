module Page.Strategy exposing (view)

import Data exposing (Data, StrategyObjective)
import Html exposing (..)
import Html.Attributes exposing (..)
import Route
import View


fitLabel : Data -> String -> String
fitLabel data fit =
    data.strategy.fitKey
        |> List.filter (\( k, _ ) -> k == fit)
        |> List.head
        |> Maybe.map Tuple.second
        |> Maybe.withDefault fit


view : Data -> Html msg
view data =
    let
        s =
            data.strategy

        count f =
            List.length (List.filter (\o -> o.fit == f) s.objectives)
    in
    div []
        [ View.pageHeader "Strategy 2030"
            "How Euler serves the Cardano 2030 strategy"
            [ div [ class "why" ] (List.map (\t -> p [ class "lede" ] [ text t ]) s.why)
            , p [ class "muted" ] [ a [ href s.url ] [ text s.title ], text (" · " ++ s.approved) ]
            ]
        , div [ class "stats" ]
            (List.map (\( k, v ) -> statBox (String.fromInt (count k)) v) s.fitKey)
        , View.section "Strategy objectives and the Euler work behind them"
            [ div [ class "line-items" ] (List.map (objectiveCard data) s.objectives) ]
        , View.section "Strategy KPIs Euler bears on"
            [ div [ class "tablebox" ]
                [ table []
                    [ thead [] [ tr [] [ th [] [ text "KPI" ], th [] [ text "2030 target" ], th [] [ text "Euler" ] ] ]
                    , tbody [] (List.map (\k -> tr [] [ td [] [ strong [] [ text k.metric ] ], td [] [ text k.target ], td [] [ text k.euler ] ]) s.kpis)
                    ]
                ]
            ]
        , View.section "Outside Euler's scope"
            [ ul [] (List.map (\t -> li [] [ text t ]) s.notMapped) ]
        ]


objectiveCard : Data -> StrategyObjective -> Html msg
objectiveCard data o =
    let
        items =
            List.filter (\i -> List.member i.id o.planItems) data.plan.items
    in
    article [ class ("line-item fit-" ++ o.fit) ]
        [ div [ class "li-head" ]
            [ h3 [] [ span [ class "mono muted" ] [ text o.area ], text (" " ++ o.title) ]
            , span [ class ("pill fit-" ++ o.fit) ] [ text (fitLabel data o.fit) ]
            ]
        , p [ class "muted" ] [ text (o.pillar ++ " · " ++ o.group) ]
        , dl []
            [ dt [] [ text "Strategy" ]
            , dd [] [ text o.aim ]
            , dt [] [ text "Euler" ]
            , dd [] [ text o.euler ]
            ]
        , div [ class "li-links" ]
            [ div [] [ span [ class "k" ] [ text "Workstreams" ], View.workstreamChips data o.workstreams ]
            , if List.isEmpty items then
                text ""

              else
                div []
                    [ span [ class "k" ] [ text "Plan" ]
                    , div [ class "chips" ]
                        (List.map (\i -> a [ class "chip", Route.href Route.Plan, title i.label ] [ span [ class "mono" ] [ text i.id ], text (shorten i.label) ]) items)
                    ]
            , if List.isEmpty o.lineItems then
                text ""

              else
                div []
                    [ span [ class "k" ] [ text "Proposal" ]
                    , div [ class "chips" ] (List.map (lineItemChip data) o.lineItems)
                    ]
            ]
        ]


lineItemChip : Data -> String -> Html msg
lineItemChip data id =
    let
        name =
            Data.proposalItems data
                |> List.filter (\( _, li ) -> li.id == id)
                |> List.head
                |> Maybe.map (\( _, li ) -> li.title)
                |> Maybe.withDefault ""
    in
    a [ class "chip", Route.href Route.Proposal ] [ span [ class "mono" ] [ text id ], text name ]


shorten : String -> String
shorten label =
    case String.split ":" label of
        first :: _ :: _ ->
            first

        _ ->
            label


statBox : String -> String -> Html msg
statBox v k =
    div [ class "stat" ] [ span [ class "v" ] [ text v ], span [ class "k" ] [ text k ] ]
