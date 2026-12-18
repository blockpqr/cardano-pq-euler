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

        ownedTasks =
            Data.tasksForTeam data team.id

        laneIds =
            data.plan.lanes |> List.filter (\l -> l.team == Just team.id) |> List.map .id

        items =
            List.filter (\i -> List.member i.lane laneIds) data.plan.items

        releases =
            List.filter (\r -> List.member team.id r.teams) data.releases
    in
    div []
        [ View.pageHeader "Team"
            team.name
            [ p [ class "lede" ] [ text team.scope ]
            , p []
                [ strong [] [ text "Carried by: " ]
                , text team.carriedBy
                ]
            ]
        , div [ class "stats" ]
            [ statBox (String.fromInt (List.length led)) "workstreams led"
            , statBox (String.fromInt (List.length contributes)) "workstreams contributed to"
            , statBox (String.fromInt (List.length ownedTasks)) "tasks owned"
            ]
        , View.section "Tasks by window"
            [ div [ class "window-strip" ]
                (List.map
                    (\w ->
                        let
                            n =
                                List.length (List.filter (\t -> t.window == w.id) ownedTasks)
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
        , View.section "Tasks this team owns" [ View.taskTable data True ownedTasks ]
        ]


statBox : String -> String -> Html msg
statBox v k =
    div [ class "stat" ] [ span [ class "v" ] [ text v ], span [ class "k" ] [ text k ] ]
