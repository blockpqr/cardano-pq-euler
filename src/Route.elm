module Route exposing (Route(..), fromUrl, href)

{-| Hash-based routes (#/heatmap) so the site works on any static host.
-}

import Html
import Html.Attributes as A
import Url exposing (Url)


type Route
    = Overview
    | Work
    | Heatmap
    | Team String
    | Workstream String (Maybe Int)
    | Plan
    | Design
    | Strategy
    | Budget
    | NotFound


fromUrl : Url -> Route
fromUrl url =
    let
        segments =
            url.fragment
                |> Maybe.withDefault ""
                |> String.split "/"
                |> List.filter (not << String.isEmpty)
                |> List.map (\s -> Url.percentDecode s |> Maybe.withDefault s)
    in
    case segments of
        [] ->
            Overview

        [ "work" ] ->
            Work

        [ "heatmap" ] ->
            Heatmap

        [ "team", id ] ->
            Team id

        [ "workstream", id ] ->
            Workstream id Nothing

        [ "workstream", id, window ] ->
            Workstream id (String.toInt window)

        [ "plan" ] ->
            Plan

        [ "design" ] ->
            Design

        [ "strategy" ] ->
            Strategy

        [ "budget" ] ->
            Budget

        _ ->
            NotFound


toString : Route -> String
toString route =
    "#/"
        ++ (case route of
                Overview ->
                    ""

                Work ->
                    "work"

                Heatmap ->
                    "heatmap"

                Team id ->
                    "team/" ++ id

                Workstream id Nothing ->
                    "workstream/" ++ id

                Workstream id (Just w) ->
                    "workstream/" ++ id ++ "/" ++ String.fromInt w

                Plan ->
                    "plan"

                Design ->
                    "design"

                Strategy ->
                    "strategy"

                Budget ->
                    "budget"

                NotFound ->
                    ""
           )


href : Route -> Html.Attribute msg
href route =
    A.href (toString route)
