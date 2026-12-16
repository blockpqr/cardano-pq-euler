module Page.Workstream exposing (view)

import Data exposing (Data, Ownership(..), Workstream)
import Html exposing (..)
import Html.Attributes exposing (..)
import Page.Plan
import Route
import View


view : Data -> String -> Maybe Int -> Html msg
view data wsId window =
    case Data.workstreamById data wsId of
        Nothing ->
            p [] [ text ("No workstream " ++ wsId ++ ".") ]

        Just ws ->
            viewWorkstream data ws window


viewWorkstream : Data -> Workstream -> Maybe Int -> Html msg
viewWorkstream data ws selected =
    let
        tasks =
            Data.tasksForWorkstream data ws.id

        shown =
            case selected of
                Just w ->
                    List.filter (\t -> t.window == w) tasks

                Nothing ->
                    tasks

        items =
            List.filter (\i -> List.member ws.id i.workstreams) data.plan.items

        lineItems =
            Data.proposalItems data |> List.filter (\( _, li ) -> List.member ws.id li.workstreams)

        owners =
            List.sortBy
                (\( _, o ) ->
                    if o == Primary then
                        0

                    else
                        1
                )
                ws.owners
    in
    div []
        [ View.pageHeader ("Workstream " ++ ws.id)
            ws.name
            [ p [ class "lede" ] [ text ws.summary ]
            , div [ class "chips" ]
                [ View.impactPill ws.impact
                , if ws.minPQ then
                    span [ class "pill" ] [ text "In the MinPQ set" ]

                  else
                    text ""
                , case ws.ioWorkPackage of
                    Just wp ->
                        span [ class "pill" ] [ text ("Research programme " ++ wp) ]

                    Nothing ->
                        text ""
                ]
            ]
        , p [] [ text ws.description ]
        , View.section "Owners"
            [ div [ class "chips" ]
                (List.map
                    (\( t, o ) ->
                        span [ class "owner-entry" ]
                            [ View.teamChip data t
                            , span [ class "muted" ]
                                [ text
                                    (if o == Primary then
                                        " primary"

                                     else
                                        " contributes"
                                    )
                                ]
                            ]
                    )
                    owners
                )
            ]
        , if List.isEmpty ws.cips && ws.cipNote == Nothing then
            text ""

          else
            View.section "CIP drafts"
                [ div [ class "chips" ] (List.map (\( pr, cov ) -> span [ class "pill" ] [ text ("#" ++ String.fromInt pr ++ " · " ++ cov) ]) ws.cips)
                , p [] [ text (Maybe.withDefault "" ws.cipNote) ]
                ]
        , View.section "Tasks"
            [ div [ class "window-strip" ]
                (a
                    [ classList [ ( "window-cell", True ), ( "active", selected == Nothing ) ], Route.href (Route.Workstream ws.id Nothing) ]
                    [ span [ class "mono" ] [ text (String.fromInt (List.length tasks)) ], span [] [ text "All" ] ]
                    :: List.map
                        (\w ->
                            let
                                n =
                                    List.length (List.filter (\t -> t.window == w.id) tasks)
                            in
                            a
                                [ classList [ ( "window-cell", True ), ( View.heatClass n, True ), ( "active", selected == Just w.id ) ]
                                , Route.href (Route.Workstream ws.id (Just w.id))
                                ]
                                [ span [ class "mono" ] [ text (String.fromInt n) ], span [] [ text w.label ] ]
                        )
                        data.windows
                )
            , View.taskTable data False shown
            ]
        , if List.isEmpty items then
            text ""

          else
            View.section "Plan items" [ Page.Plan.gantt data items ]
        , if List.isEmpty lineItems then
            text ""

          else
            View.section "Proposal line items"
                [ ul [ class "plain" ]
                    (List.map (\( part, li ) -> Html.li [] [ a [ Route.href Route.Proposal ] [ span [ class "mono muted" ] [ text li.id ], text (" " ++ part.title ++ " · " ++ li.title) ], text " ", View.coverageBadge li.coverage ]) lineItems)
                ]
        ]
