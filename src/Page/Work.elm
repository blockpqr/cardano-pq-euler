module Page.Work exposing (Filters, Handlers, emptyFilters, view)

{-| The full book of work: every workstream and task, filterable by team, window and text.
-}

import Data exposing (Data, Ownership(..), WorkTask, Workstream)
import Html exposing (..)
import Html.Attributes exposing (..)
import Html.Events exposing (onClick, onInput)
import Route
import View


type alias Filters =
    { team : String
    , window : String
    , query : String
    }


type alias Handlers msg =
    { onTeam : String -> msg
    , onWindow : String -> msg
    , onQuery : String -> msg
    }


emptyFilters : Filters
emptyFilters =
    { team = "", window = "", query = "" }


matchesTask : Filters -> WorkTask -> Bool
matchesTask f t =
    let
        q =
            String.toLower (String.trim f.query)
    in
    (f.window == "" || String.fromInt t.window == f.window)
        && (q == "" || String.contains q (String.toLower (t.id ++ " " ++ t.title ++ " " ++ t.evidence)))


matchesWorkstream : Filters -> Workstream -> Bool
matchesWorkstream f ws =
    f.team == "" || Data.teamRole f.team ws /= Nothing


view : Handlers msg -> Filters -> Data -> Html msg
view h f data =
    let
        groups =
            data.workstreams
                |> List.filter (matchesWorkstream f)
                |> List.map (\ws -> ( ws, List.filter (matchesTask f) (Data.tasksForWorkstream data ws.id) ))
                |> List.filter (\( ws, ts ) -> not (List.isEmpty ts) || (String.trim f.query /= "" && String.contains (String.toLower f.query) (String.toLower ws.name)))

        shown =
            List.sum (List.map (Tuple.second >> List.length) groups)
    in
    div []
        [ View.pageHeader "Book of work"
            "Everything Euler needs"
            [ p [ class "lede" ] [ text ("Every task across the " ++ String.fromInt (List.length data.workstreams) ++ " workstreams, with its 2027 window and the evidence that closes it. Tasks come from the PQ programme workbook, the delivery plan and the Euler plan.") ] ]
        , windowStrip h f data
        , div [ class "filters" ]
            [ label []
                [ text "Team"
                , select [ onInput h.onTeam, value f.team ]
                    (option [ value "" ] [ text "All teams" ] :: List.map (\t -> option [ value t.id, selected (t.id == f.team) ] [ text t.name ]) data.teams)
                ]
            , label []
                [ text "When"
                , select [ onInput h.onWindow, value f.window ]
                    (option [ value "" ] [ text "Any time" ] :: List.map (\w -> option [ value (String.fromInt w.id), selected (String.fromInt w.id == f.window) ] [ text (w.label ++ " · " ++ w.range) ]) data.windows)
                ]
            , label [ class "grow" ]
                [ text "Search"
                , input [ type_ "search", placeholder "Task ID, words in the task or its evidence", value f.query, onInput h.onQuery ] []
                ]
            , p [ class "muted count" ] [ text (String.fromInt shown ++ " of " ++ String.fromInt (List.length data.tasks) ++ " tasks") ]
            ]
        , div [ class "ws-list" ] (List.map (workstreamBlock data f) groups)
        ]


{-| Tasks per 2027 window as clickable tiles; clicking one filters to it, clicking it again clears.
-}
windowStrip : Handlers msg -> Filters -> Data -> Html msg
windowStrip h f data =
    let
        total =
            Basics.max 1 (List.length data.tasks)

        tile w =
            let
                n =
                    List.length (List.filter (\t -> t.window == w.id) data.tasks)

                id =
                    String.fromInt w.id

                active =
                    f.window == id
            in
            button
                [ type_ "button"
                , classList [ ( "wtile w" ++ id, True ), ( "active", active ), ( "dim", f.window /= "" && not active ) ]
                , onClick
                    (h.onWindow
                        (if active then
                            ""

                         else
                            id
                        )
                    )
                , attribute "aria-pressed" (if active then "true" else "false")
                , title w.summary
                ]
                [ span [ class "wtile-label" ] [ text w.label ]
                , span [ class "wtile-n" ] [ text (String.fromInt n) ]
                , span [ class "wtile-range" ] [ text (w.range ++ " · " ++ String.fromInt (round (toFloat n / toFloat total * 100)) ++ "%") ]
                , span [ class "wtile-bar" ] [ Html.i [ style "width" (String.fromFloat (toFloat n / toFloat total * 100) ++ "%") ] [] ]
                ]
    in
    div [ class "wstrip", attribute "aria-label" "Tasks by window" ] (List.map tile data.windows)


{-| A workstream's tasks split by window, as one stacked bar.
-}
mix : List WorkTask -> Html msg
mix tasks =
    let
        total =
            Basics.max 1 (List.length tasks)
    in
    span [ class "mix", attribute "aria-hidden" "true" ]
        (List.map
            (\w ->
                let
                    n =
                        List.length (List.filter (\t -> t.window == w) tasks)
                in
                if n == 0 then
                    text ""

                else
                    Html.i [ class ("w" ++ String.fromInt w), style "flex" (String.fromInt n) ] []
            )
            (List.range 0 4)
        )


workstreamBlock : Data -> Filters -> ( Workstream, List WorkTask ) -> Html msg
workstreamBlock data f ( ws, tasks ) =
    Html.section [ class ("ws-block impact-edge-" ++ String.toLower ws.impact) ]
        [ div [ class "ws-head" ]
            [ a [ class "ws-id", Route.href (Route.Workstream ws.id Nothing) ] [ text ws.id ]
            , h2 []
                [ a [ Route.href (Route.Workstream ws.id Nothing) ] [ text ws.name ] ]
            , View.impactPill ws.impact
            , if f.team /= "" then
                span [ class "muted" ]
                    [ text
                        (case Data.teamRole f.team ws of
                            Just Primary ->
                                "primary owner"

                            Just Contributes ->
                                "contributes"

                            Nothing ->
                                ""
                        )
                    ]

              else
                text ""
            ]
        , div [ class "ws-meta" ]
            [ p [ class "muted" ] [ text ws.summary ]
            , span [ class "ws-count" ] [ strong [] [ text (String.fromInt (List.length tasks)) ], text " tasks" ]
            , mix tasks
            ]
        , View.teamChips data
            (List.map Tuple.first
                (List.sortBy
                    (\( _, o ) ->
                        if o == Primary then
                            0

                        else
                            1
                    )
                    ws.owners
                )
            )
        , View.taskTable data False tasks
        ]
