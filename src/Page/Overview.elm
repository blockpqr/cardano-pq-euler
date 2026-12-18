module Page.Overview exposing (view)

import Data exposing (Data)
import Html exposing (..)
import Html.Attributes exposing (..)
import Route
import View


view : Html msg -> Data -> Html msg
view wire data =
    let
        m =
            data.meta

        planned =
            List.filter (\r -> r.status == "planned") data.releases

        count =
            List.length >> String.fromInt
    in
    div []
        [ hero m (Maybe.withDefault 0 (monthOffset m.asOf))
        , wire
        , plan m (Maybe.withDefault 0 (monthOffset m.asOf))
        , Html.section [ class "explore", attribute "aria-label" "Explore the plan" ]
            [ div [ class "explore-head" ]
                [ span [ class "kicker" ] [ text "Break it down" ]
                , h2 [] [ text "Every task, team and decision, in the open." ]
                ]
            , div [ class "explore-grid" ]
                [ card "ledger" Route.Work (count data.tasks) "tasks" "Book of work" [ "Tasks", "Owners", "Evidence" ] "Every task by workstream, team and 2027 window."
                , card "network" Route.Heatmap (count data.workstreams) "workstreams" "Heat map" [ "Teams", "Quarters", "Load" ] "Where the work lands each quarter, and who owns it."
                , card "consensus" Route.Plan (count planned) "testnet releases" "Plan and releases" [ "Timeline", "Releases", "Critical path" ] "The 2027 timeline by team and what each release shows."
                , card "research" Route.Design (count data.decisions.decisions) "decisions" "Design" [ "Keys", "Decisions", "CIPs" ] "How each key moves to post-quantum, and why."
                , card "performance" Route.Strategy (count data.strategy.objectives) "objectives" "Strategy 2030" [ "Strategy", "Objectives", "KPIs" ] "How Euler serves Cardano's 2030 strategy."
                ]
            ]
        , future m.later
        ]




{-| The year in four quarters, each a column that steps down from the last.
A bar across the top fills to today and marks each milestone; the columns
list them under their quarter.
-}
plan : Data.Meta -> Float -> Html msg
plan m now =
    let
        quarterOf ms =
            (ceiling ms.month - 1) // 3

        pct x =
            String.fromFloat (clamp 0 100 (x / 12 * 100)) ++ "%"

        sorted =
            List.sortBy .month m.milestones

        column qi q =
            let
                state =
                    if now >= toFloat (qi * 3 + 3) then
                        "done"

                    else if now >= toFloat (qi * 3) then
                        "current"

                    else
                        "todo"
            in
            div [ class ("quarter " ++ state), attribute "style" ("--step: " ++ String.fromInt qi) ]
                [ div [ class "q-head" ]
                    [ span [ class "q-label" ] [ text q.label ]
                    , span [ class "q-range" ] [ text q.range ]
                    ]
                , h3 [] [ text q.theme ]
                , ol [ class "q-miles" ]
                    (sorted
                        |> List.filter (\ms -> quarterOf ms == qi)
                        |> List.map
                            (\ms ->
                                li [ classList [ ( "key", ms.key ), ( "done", ms.month <= now ) ] ]
                                    [ span [ class "q-when" ] [ text (when ms) ], span [] [ text ms.label ] ]
                            )
                    )
                ]
    in
    Html.section [ class "plan-year", attribute "aria-label" "2027 plan by quarter" ]
        [ div [ class "plan-intro" ]
            [ h2 [] [ text "2027, quarter by quarter" ]
            , p [ class "muted" ] [ text m.summary ]
            ]
        , div [ class "year-bar", attribute "aria-hidden" "true" ]
            (div [ class "year-fill", style "width" (pct now) ] []
                :: div [ class "year-now", style "left" (pct now) ] [ b [] [ text "Now" ] ]
                :: List.map
                    (\ms -> i [ classList [ ( "year-dot", True ), ( "key", ms.key ) ], style "left" (pct (ms.month - 0.12)), title (ms.label ++ " · " ++ when ms) ] [])
                    sorted
            )
        , div [ class "quarters" ] (List.indexedMap column m.quarters)
        ]


{-| What follows Euler, drawn as the road continuing past the 2027 fork:
a dashed line leading on, each step a little further out.
-}
future : List Data.LaterItem -> Html msg
future items =
    Html.section [ class "future", attribute "aria-label" "After Euler" ]
        [ div [ class "future-head" ]
            [ span [ class "kicker" ] [ text "Beyond 2027" ]
            , h2 [] [ text "Euler is the first step. The transition continues." ]
            , p [ class "muted" ] [ text "Once Euler is on mainnet, the next hard fork takes on the rules deferred from it, so governance can decide when to apply them." ]
            ]
        , ol [ class "future-road" ]
            (li [ class "future-start" ] [ span [ class "dot" ] [], strong [] [ text "Euler on mainnet" ], span [ class "mono" ] [ text "Nov 2027" ] ]
                :: List.indexedMap
                    (\i it ->
                        li [ classList [ ( "future-step", True ), ( "open", it.tag == "To be agreed" ) ], attribute "style" ("--c: var(--" ++ futureColour i ++ ")") ]
                            [ span [ class "dot" ] []
                            , div [ class "future-card" ]
                                [ div [ class "future-row" ]
                                    [ span [ class "future-num" ] [ text (String.padLeft 2 '0' (String.fromInt (i + 1))) ]
                                    , span [ class "future-tag" ] [ text it.tag ]
                                    ]
                                , h3 [] [ text it.title ]
                                , p [] [ text it.text ]
                                , span [ class "future-ref" ] [ text it.ref ]
                                ]
                            ]
                    )
                    items
            )
        ]


futureColour : Int -> String
futureColour i =
    [ "ledger", "consensus", "network", "wallets", "hydra" ]
        |> List.drop (modBy 5 i)
        |> List.head
        |> Maybe.withDefault "accent"


hero : Data.Meta -> Float -> Html msg
hero m now =
    let
        upcoming =
            List.filter (\ms -> ms.month > now) (List.sortBy .month m.milestones)

        target =
            List.filter .key m.milestones |> List.sortBy .month |> List.reverse |> List.head

        fact k ms =
            div [ class "fact" ] [ span [ class "k" ] [ text k ], strong [] [ text ms.label ], span [ class "mono" ] [ text (when ms) ] ]

        countdown ms =
            let
                months =
                    round (ms.month - now)
            in
            if months > 0 then
                Just
                    (div [ class "countdown" ]
                        [ span [ class "v" ] [ text (String.fromInt months) ]
                        , span [ class "u" ] [ text "months to mainnet" ]
                        ]
                    )

            else
                Nothing

        -- The last word of the title gets the gradient.
        titleParts =
            case List.reverse (String.words m.title) of
                last :: rest ->
                    [ text (String.join " " (List.reverse rest) ++ " "), span [ class "grad" ] [ text last ] ]

                [] ->
                    [ text m.title ]
    in
    header [ class "hero" ]
        [ div [ class "hero-text" ]
            [ span [ class "kicker" ] [ text m.kicker ]
            , h1 [] titleParts
            , p [ class "lede" ] [ text m.headline ]
            , p [ class "reassure" ] [ text m.reassure ]
            ]
        , div [ class "hero-panel" ]
            (span [ class "eyebrow" ] [ text ("Readiness · as of " ++ m.asOf) ]
                :: List.filterMap identity
                    [ Maybe.andThen countdown target
                    , Maybe.map (fact "Next") (List.head upcoming)
                    , Maybe.map (fact "Target") target
                    ]
                ++ [ p [ class "status" ] [ text m.status ] ]
            )
        , ol [ class "stages", attribute "aria-label" "Readiness stages" ] (stages now m.stages)
        ]


{-| The stage we're in is the last one already entered; earlier ones are done.
-}
stages : Float -> List Data.Stage -> List (Html msg)
stages now all =
    let
        current =
            List.filter (\s -> s.month <= now) all |> List.length
    in
    List.indexedMap
        (\i s ->
            let
                state =
                    if i + 1 < current then
                        "done"

                    else if i + 1 == current then
                        "current"

                    else
                        "todo"
            in
            li [ class state, attribute "aria-current" (if state == "current" then "step" else "false") ]
                [ span [ class "seg" ] [], strong [] [ text s.label ], span [ class "mono" ] [ text (if state == "current" then "Now" else s.when) ] ]
        )
        all


{-| Month offset of an ISO date ("2027-03-15" is about 2.5), or Nothing.
-}
monthOffset : String -> Maybe Float
monthOffset iso =
    case List.map String.toInt (String.split "-" iso) of
        [ Just y, Just mo, Just d ] ->
            Just (toFloat ((y - 2027) * 12 + mo - 1) + toFloat (d - 1) / 30.5)

        _ ->
            Nothing




{-| A milestone's own date if it has one, otherwise the end of its month.
-}
when : Data.Milestone -> String
when ms =
    Maybe.withDefault (View.endOfMonth ms.month) ms.date




card : String -> Route.Route -> String -> String -> String -> List String -> String -> Html msg
card colour route value unit title_ tags body =
    a [ class "explore-card", Route.href route, attribute "style" ("--c: var(--" ++ colour ++ ")") ]
        [ div [ class "explore-num" ] [ span [ class "v" ] [ text value ], span [ class "u" ] [ text unit ] ]
        , h3 [] [ text title_, span [ class "arrow", attribute "aria-hidden" "true" ] [ text " →" ] ]
        , ul [ class "tags" ] (List.map (\t -> li [] [ text t ]) tags)
        , p [] [ text body ]
        ]
