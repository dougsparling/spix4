module Shared.Msg exposing (..)

{-| -}


{-| Normally, this value would live in "Shared.elm"
but that would lead to a circular dependency import cycle.

For that reason, both `Shared.Model` and `Shared.Msg` are in their
own file, so they can be imported by `Effect.elm`

-}
type Msg
    = NoOp
    | Event EventType


type EventType
    = Unsupported
      -- output
    | Line LineData
    | Dialogue DialogueData
      -- input
    | Choices ChoiceData
    | Prompt PromptData
      -- pacing
    | Blank
    | Pause


type alias LineData =
    { text : String
    , color : Maybe String
    }


type alias DialogueData =
    { name : String
    , text : String
    }


type alias PromptData =
    { label : String
    }


type alias Choice =
    { key : String
    , text : String
    }


type alias ChoiceData =
    List Choice
