module Page.Heatmap exposing (view)

{-| Workstreams × 2027 windows (task counts) × owning teams. Every cell, row and team links through.
-}

import Data exposing (Data, Team, Workstream)
import Html exposing (..)
import Html.Attributes exposing (..)
import Route
import View


view : Data -> Html msg
view data =
    div []
        [ View.pageHeader "Heat map"
            "Where the work lands, and who owns it"
            [ p [ class "lede" ] [ text "Each cell counts the tasks in a workstream scheduled in that window. Click a cell for those tasks, a workstream for its detail, or a team for everything it owns." ] ]
        , div [ class "team-cards" ] (List.map (teamCard data) data.teams)
        , div [ class "legend" ]
            [ span [] [ text "Tasks per window" ]
            , span [ class "ramp" ] (List.map (\n -> span [ class ("heat-" ++ String.fromInt n) ] []) (List.range 0 5))
            , span [] [ text "0 → 9+" ]
            , span [] [ span [ class "own own-primary" ] [], text " primary owner" ]
            , span [] [ span [ class "own own-contributes" ] [], text " contributes" ]
            , span [] [ span [ class "pill new" ] [ text "NEW" ], text " added in the Euler plan" ]
            ]
        , div [ class "tablebox heatbox" ]
            [ table [ class "heat" ]
                [ thead []
                    [ tr [ class "grp" ]
                        [ th [ class "ws" ] [], th [] [], th [ class "sep", colspan (List.length data.windows) ] [ text "2027 plan window" ], th [ class "sep", colspan (List.length data.teams) ] [ text "Owning team" ] ]
                    , tr []
                        (th [ class "ws" ] [ text "Workstream" ]
                            :: th [] [ text "Impact" ]
                            :: List.indexedMap (\i w -> th [ classList [ ( "sep", i == 0 ), ( "win-col", True ) ], title (w.label ++ " · " ++ w.range ++ ": " ++ w.summary) ] [ span [ class ("win-label w" ++ String.fromInt w.id) ] [ text (shortWindow w.label) ] ]) data.windows
                            ++ List.indexedMap (\i t -> th [ classList [ ( "sep", i == 0 ), ( "team-col", True ), ( "slant", True ) ] ] [ div [] [ a [ Route.href (Route.Team t.id), class ("team-" ++ t.id), title t.name ] [ text t.name ] ] ]) data.teams
                        )
                    ]
                , tbody [] (List.map (row data) data.workstreams)
                , tfoot [] [ totals data ]
                ]
            ]
        ]


{-| "Q1 2027" becomes "Q1"; labels without a quarter ("2028+") stay as they are.
-}
shortWindow : String -> String
shortWindow label =
    case String.words label of
        q :: _ ->
            if String.startsWith "Q" q then
                q

            else
                label

        [] ->
            label


teamCard : Data -> Team -> Html msg
teamCard data t =
    let
        led =
            List.filter (\ws -> Data.primaryOwner ws == Just t.id) data.workstreams

        taskCount =
            List.length (Data.tasksForTeam data t.id)
    in
    a [ class ("team-card team-" ++ t.id), Route.href (Route.Team t.id) ]
        [ span [ class "name" ] [ span [ class "dot" ] [], text t.name ]
        , span [ class "num" ] [ text (String.fromInt taskCount), small [] [ text (" tasks · leads " ++ String.fromInt (List.length led) ++ " workstreams") ] ]
        , span [ class "who" ] [ text t.carriedBy ]
        ]


row : Data -> Workstream -> Html msg
row data ws =
    let
        tasks =
            Data.tasksForWorkstream data ws.id
    in
    tr []
        (td [ class "ws" ]
            [ a [ Route.href (Route.Workstream ws.id Nothing) ]
                [ span [ class "mono muted" ] [ text ws.id ]
                , if ws.addedInEulerPlan then
                    span [ class "pill new" ] [ text "NEW" ]

                  else
                    text ""
                , span [ class "t" ] [ text ws.name ]
                , span [ class "s" ] [ text ws.summary ]
                ]
            ]
            :: td [] [ View.impactPill ws.impact ]
            :: List.indexedMap
                (\i w ->
                    let
                        n =
                            List.length (List.filter (\t -> t.window == w.id) tasks)
                    in
                    td [ classList [ ( "heat-cell", True ), ( View.heatClass n, True ), ( "sep", i == 0 ) ] ]
                        [ if n > 0 then
                            a [ Route.href (Route.Workstream ws.id (Just w.id)), title (ws.id ++ " · " ++ w.label ++ ": " ++ String.fromInt n ++ " tasks") ] [ text (String.fromInt n) ]

                          else
                            span [ class "muted" ] [ text "·" ]
                        ]
                )
                data.windows
            ++ List.indexedMap (\i t -> td [ classList [ ( "own-cell", True ), ( "sep", i == 0 ), ( "team-" ++ t.id, True ) ] ] [ View.ownerMark (Data.teamRole t.id ws) ]) data.teams
        )


totals : Data -> Html msg
totals data =
    tr []
        (td [ class "ws" ] [ text "Total tasks" ]
            :: td [] []
            :: List.indexedMap (\i w -> td [ classList [ ( "sep", i == 0 ) ], class "mono" ] [ text (String.fromInt (List.length (List.filter (\t -> t.window == w.id) data.tasks))) ]) data.windows
            ++ List.indexedMap
                (\i t ->
                    td [ classList [ ( "sep", i == 0 ) ], class "mono", title "Workstreams this team leads" ]
                        [ text (String.fromInt (List.length (List.filter (\ws -> Data.primaryOwner ws == Just t.id) data.workstreams)) ++ " WS") ]
                )
                data.teams
        )
