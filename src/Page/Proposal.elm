module Page.Proposal exposing (view)

{-| Each line item in BlockPQR's 2027/8 proposal, tied to the Euler work that delivers it.
-}

import Data exposing (Data, LineItem, Part)
import Html exposing (..)
import Html.Attributes exposing (..)
import View


view : Data -> Html msg
view data =
    let
        prop =
            data.proposal

        items =
            Data.proposalItems data

        count c =
            List.length (List.filter (\( _, li ) -> li.coverage == c) items)
    in
    div []
        [ View.pageHeader "Proposal mapping"
            prop.title
            [ p [ class "lede" ] [ text ("Theme: " ++ prop.theme ++ ".") ] ]
        , div [ class "stats" ]
            [ statBox (String.fromInt (List.length items)) "line items"
            , statBox (String.fromInt (count "covered")) "covered by the Euler plan"
            , statBox (String.fromInt (count "partial")) "partly covered"
            , statBox (String.fromInt (count "ecosystem")) "mostly ecosystem"
            ]
        , div [ class "legend" ]
            (List.map (\( k, v ) -> span [ class "legend-item" ] [ View.coverageBadge k, text (" " ++ v) ]) prop.coverageKey)
        , div [] (List.map (partBlock data) prop.parts)
        , if List.isEmpty prop.notMapped then
            text ""

          else
            View.section "Not itemised in the proposal"
                (List.map (\( t, n ) -> p [] [ strong [] [ text (t ++ ". ") ], text n ]) prop.notMapped)
        ]


partBlock : Data -> Part -> Html msg
partBlock data part =
    Html.section [ class "part" ]
        [ h2 [] [ span [ class "mono muted" ] [ text part.id ], text (" " ++ part.title), span [ class "muted sub" ] [ text (" · " ++ part.subtitle) ] ]
        , p [ class "muted" ] [ text part.summary ]
        , div [ class "line-items" ] (List.map (lineItemCard data) part.lineItems)
        ]


lineItemCard : Data -> LineItem -> Html msg
lineItemCard data li =
    let
        tasks =
            List.filterMap (Data.taskById data) li.tasks
    in
    article [ class ("line-item cov-" ++ li.coverage), id li.id ]
        [ div [ class "li-head" ]
            [ h3 [] [ span [ class "mono muted" ] [ text li.id ], text (" " ++ li.title) ]
            , View.coverageBadge li.coverage
            ]
        , dl []
            [ dt [] [ text "What has to happen" ]
            , dd [] [ text li.whatHasToHappen ]
            , dt [] [ text "Success looks like" ]
            , dd [] [ text li.success ]
            , dt [] [ text "How Euler delivers it" ]
            , dd [] [ text li.howEulerDeliversIt ]
            ]
        , if String.isEmpty li.notes then
            text ""

          else
            p [ class "note" ] [ text li.notes ]
        , div [ class "li-links" ]
            [ div [] [ span [ class "k" ] [ text "Teams" ], View.teamChips data li.teams ]
            , div [] [ span [ class "k" ] [ text "Workstreams" ], View.workstreamChips data li.workstreams ]
            , if List.isEmpty li.releases then
                text ""

              else
                div [] [ span [ class "k" ] [ text "Testnet" ], div [ class "chips" ] (List.map (View.releaseChip data) li.releases) ]
            ]
        , details []
            [ summary [] [ text (String.fromInt (List.length tasks) ++ " tasks") ]
            , View.taskTable data True tasks
            ]
        ]


statBox : String -> String -> Html msg
statBox v k =
    div [ class "stat" ] [ span [ class "v" ] [ text v ], span [ class "k" ] [ text k ] ]
