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


fitColour : String -> String
fitColour fit =
    case fit of
        "core" ->
            "good"

        "direct" ->
            "accent"

        "enables" ->
            "consensus"

        "supports" ->
            "research"

        _ ->
            "ecosystem"


colour : String -> Attribute msg
colour c =
    attribute "style" ("--c: var(--" ++ c ++ ")")


head_ : String -> String -> Html msg
head_ kicker title_ =
    div [ class "section-head" ] [ span [ class "kicker" ] [ text kicker ], h2 [] [ text title_ ] ]


{-| The four paragraphs of the case, each with a short heading.
-}
whyTitles : List String
whyTitles =
    [ "The ask", "Why it matters", "The timing", "Euler's answer" ]


view : Data -> Html msg
view data =
    let
        s =
            data.strategy

        count f =
            List.length (List.filter (\o -> o.fit == f) s.objectives)

        order o =
            s.fitKey
                |> List.indexedMap (\n ( k, _ ) -> ( k, n ))
                |> List.filter (\( k, _ ) -> k == o.fit)
                |> List.head
                |> Maybe.map Tuple.second
                |> Maybe.withDefault 99
    in
    div []
        [ View.pageHeader "Strategy 2030"
            "How Euler serves the Cardano 2030 strategy"
            [ p [ class "lede" ] [ text "Post-quantum readiness is objective I.2 of the strategy DReps approved, and the rest of it stands on that safety." ]
            , p [ class "muted" ] [ a [ href s.url ] [ text s.title ], text (" · " ++ s.approved) ]
            ]
        , Html.section [ class "block" ]
            [ head_ "The case" "Why Euler is strategy work."
            , div [ class "why-grid" ]
                (List.map2
                    (\t body -> div [ class "why-card" ] [ h3 [] [ text t ], p [] [ text body ] ])
                    whyTitles
                    s.why
                )
            ]
        , Html.section [ class "block" ]
            [ head_ "Objectives" "Where Euler meets the strategy."
            , div [ class "fit-strip" ]
                (List.map
                    (\( k, v ) ->
                        div [ class "fit-tile", colour (fitColour k) ]
                            [ span [ class "fit-n" ] [ text (String.fromInt (count k)) ], span [ class "fit-k" ] [ text v ] ]
                    )
                    s.fitKey
                )
            , div [ class "obj-grid" ] (List.map (objectiveCard data) (List.sortBy order s.objectives))
            ]
        , Html.section [ class "block" ]
            [ head_ "KPIs" "The 2030 targets Euler bears on."
            , div [ class "kpi-grid" ]
                (List.map
                    (\k ->
                        div [ class "kpi" ]
                            [ span [ class "kpi-metric" ] [ text k.metric ]
                            , strong [ class "kpi-target" ] [ text k.target ]
                            , p [] [ text k.euler ]
                            ]
                    )
                    s.kpis
                )
            ]
        , Html.section [ class "block" ]
            [ head_ "Out of scope" "What Euler leaves to others."
            , ul [ class "later-list" ] (List.map (\t -> li [] [ span [] [ text t ] ]) s.notMapped)
            ]
        ]


objectiveCard : Data -> StrategyObjective -> Html msg
objectiveCard data o =
    let
        items =
            List.filter (\i -> List.member i.id o.planItems) data.plan.items
    in
    article [ class "obj", colour (fitColour o.fit) ]
        [ div [ class "obj-top" ]
            [ span [ class "obj-area" ] [ text o.area ]
            , span [ class "obj-fit" ] [ text (fitLabel data o.fit) ]
            ]
        , h3 [] [ text o.title ]
        , p [ class "obj-pillar" ] [ text (o.pillar ++ " · " ++ o.group) ]
        , div [ class "obj-pair" ]
            [ div [] [ span [] [ text "Strategy" ], p [] [ text o.aim ] ]
            , div [ class "euler" ] [ span [] [ text "Euler" ], p [] [ text o.euler ] ]
            ]
        , View.workstreamChips data o.workstreams
        , if List.isEmpty items then
            text ""

          else
            details []
                [ summary [] [ text (String.fromInt (List.length items) ++ " plan items") ]
                , div [ class "chips" ]
                    (List.map (\i -> a [ class "chip", Route.href Route.Plan, title i.label ] [ span [ class "mono" ] [ text i.id ], text (shorten i.label) ]) items)
                ]
        ]


shorten : String -> String
shorten label =
    case String.split ":" label of
        first :: _ :: _ ->
            first

        _ ->
            label

