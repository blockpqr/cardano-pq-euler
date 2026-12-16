module Page.Team exposing (view)

import Data exposing (Data, Ownership(..), Team)
import Html exposing (..)
import Html.Attributes exposing (..)
import Page.Plan
import Route
import View


view : Data -> String -> Html msg
view data teamId =
    case Data.teamById data teamId of
        Nothing ->
            p [] [ text ("No team called " ++ teamId ++ ".") ]

        Just team ->
            viewTeam data team


viewTeam : Data -> Team -> Html msg
viewTeam data team =
    let
        led =
            List.filter (\ws -> Data.primaryOwner ws == Just team.id) data.workstreams

        contributes =
            List.filter (\ws -> Data.teamRole team.id ws == Just Contributes) data.workstreams

        ledTasks =
            List.concatMap (\ws -> Data.tasksForWorkstream data ws.id) led

        laneIds =
            data.plan.lanes |> List.filter (\l -> l.team == Just team.id) |> List.map .id

        items =
            List.filter (\i -> List.member i.lane laneIds) data.plan.items

        releases =
            List.filter (\r -> List.member team.id r.teams) data.releases

        lineItems =
            Data.proposalItems data |> List.filter (\( _, li ) -> List.member team.id li.teams)
    in
    div []
        [ View.pageHeader "Team"
            team.name
            [ p [ class "lede" ] [ text team.scope ]
            , p []
                [ strong [] [ text "Carried by: " ]
                , text team.carriedBy
                , if team.inBudget then
                    span [ class "pill budget" ] [ text "In BlockPQR's 2027/8 budget" ]

                  else
                    text ""
                ]
            ]
        , div [ class "stats" ]
            [ statBox (String.fromInt (List.length led)) "workstreams led"
            , statBox (String.fromInt (List.length contributes)) "workstreams contributed to"
            , statBox (String.fromInt (List.length ledTasks)) "tasks in led workstreams"
            , statBox (String.fromInt (List.length lineItems)) "proposal line items"
            ]
        , View.section "Tasks by window"
            [ div [ class "window-strip" ]
                (List.map
                    (\w ->
                        let
                            n =
                                List.length (List.filter (\t -> t.window == w.id) ledTasks)
                        in
                        div [ class ("window-cell " ++ View.heatClass n) ] [ span [ class "mono" ] [ text (String.fromInt n) ], span [] [ text w.label ] ]
                    )
                    data.windows
                )
            ]
        , View.section "Workstreams led"
            (if List.isEmpty led then
                [ p [ class "muted" ] [ text "None." ] ]

             else
                [ View.workstreamChips data (List.map .id led) ]
            )
        , View.section "Contributes to"
            (if List.isEmpty contributes then
                [ p [ class "muted" ] [ text "None." ] ]

             else
                [ View.workstreamChips data (List.map .id contributes) ]
            )
        , if List.isEmpty items then
            text ""

          else
            View.section "Plan items" [ Page.Plan.gantt data items ]
        , View.section "Testnet releases"
            (if List.isEmpty releases then
                [ p [ class "muted" ] [ text "None." ] ]

             else
                [ div [ class "chips" ] (List.map (\r -> View.releaseChip data r.id) releases) ]
            )
        , View.section "Proposal line items"
            (if List.isEmpty lineItems then
                [ p [ class "muted" ] [ text "None." ] ]

             else
                [ ul [ class "plain" ]
                    (List.map
                        (\( part, li ) ->
                            Html.li [] [ a [ Route.href Route.Proposal ] [ span [ class "mono muted" ] [ text li.id ], text (" " ++ part.title ++ " · " ++ li.title) ], text " ", View.coverageBadge li.coverage ]
                        )
                        lineItems
                    )
                ]
            )
        , View.section "Tasks in workstreams this team leads" [ View.taskTable data True ledTasks ]
        ]


statBox : String -> String -> Html msg
statBox v k =
    div [ class "stat" ] [ span [ class "v" ] [ text v ], span [ class "k" ] [ text k ] ]
