module Page.Overview exposing (view)

import Data exposing (Data)
import Html exposing (..)
import Html.Attributes exposing (..)
import Route
import View


{-| Months shown on the overview track: January 2027 to January 2028.
-}
trackMonths : Float
trackMonths =
    12.5


view : Data -> Html msg
view data =
    let
        m =
            data.meta

        planned =
            List.filter (\r -> r.status == "planned") data.releases
    in
    div []
        [ View.pageHeader ("Planning basis · as of " ++ m.asOf)
            (m.title ++ ": " ++ m.tagline)
            [ p [ class "lede" ] [ text m.summary ]
            , p [ class "status" ] [ text m.status ]
            ]
        , div [ class "track", attribute "aria-label" "2027 milestones" ]
            [ div [ class "track-months" ]
                (List.map (\n -> span [] [ text n ]) [ "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" ])
            , div [ class "track-bar" ]
                (List.indexedMap milestone (List.sortBy .month m.milestones))
            , ol [ class "track-list" ]
                (List.map (\ms -> li [] [ span [ class "mono" ] [ text (View.endOfMonth ms.month) ], text ms.label ]) (List.sortBy .month m.milestones))
            ]
        , div [ class "stats" ]
            [ stat (String.fromInt (List.length data.workstreams)) "workstreams" Route.Heatmap
            , stat (String.fromInt (List.length data.tasks)) "tasks in the book of work" Route.Work
            , stat (String.fromInt (List.length data.teams)) "owning teams" Route.Heatmap
            , stat (String.fromInt (List.length planned)) "testnet releases in 2027" Route.Plan
            ]
        , div [ class "cards" ]
            [ card Route.Work "Book of work" "Every task, by workstream, team and 2027 window, with the evidence that closes it."
            , card Route.Heatmap "Heat map" "Where the work lands each quarter and which team owns it. Click through to teams and workstreams."
            , card Route.Proposal "Proposal mapping" "Each line item in BlockPQR's 2027/8 proposal, tied to the work that delivers it."
            , card Route.Plan "Plan and releases" "The 2027 timeline by team, the critical path, and what each testnet release shows."
            , card Route.Design "Design and decisions" "How each key moves to post-quantum, the decisions behind the plan, and the CIPs."
            ]
        , View.section "Later work, outside 2027"
            [ ul [] (List.map (\l -> li [] [ text l ]) m.later) ]
        ]


milestone : Int -> Data.Milestone -> Html msg
milestone idx ms =
    let
        pct =
            Basics.min 99 (ms.month / trackMonths * 100)

        low =
            modBy 2 idx == 1
    in
    div
        [ classList [ ( "mile", True ), ( "key", ms.key ), ( "low", low ) ]
        , style "left" (String.fromFloat pct ++ "%")
        , title (ms.label ++ " · " ++ View.endOfMonth ms.month)
        ]
        [ i [] [], b [] [ text ms.label ] ]


stat : String -> String -> Route.Route -> Html msg
stat value label route =
    a [ class "stat", Route.href route ] [ span [ class "v" ] [ text value ], span [ class "k" ] [ text label ] ]


card : Route.Route -> String -> String -> Html msg
card route title_ body =
    a [ class "card", Route.href route ] [ h3 [] [ text title_ ], p [] [ text body ] ]
