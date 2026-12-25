.pragma library

function evaluate(inputText) {

    const source = String(inputText || "").trim()

    if (
        source.length === 0
        || source.length > 64
        || !/[+\-*/%^()]/.test(source)
    ) {
        return {
            valid: false,
            value: null,
            error: ""
        }
    }

    const compact = source.replace(/\s+/g, "")

    const tokens = compact.match(
        /(?:\d+(?:\.\d*)?|\.\d+|[()+\-*/%^])/g
    )

    if (
        !tokens
        || tokens.join("") !== compact
        || tokens.length > 80
    ) {
        return {
            valid: false,
            value: null,
            error: "Invalid expression"
        }
    }

    let index = 0
    let depth = 0

    function primary() {

        if (tokens[index] === "(") {

            index++

            depth++

            if (depth > 16)
                throw new Error("Expression too complex")

            const value = expression()

            if (tokens[index] !== ")")
                throw new Error("Missing closing parenthesis")

            index++

            depth--

            return value
        }

        const token = tokens[index++]

        if (
            !token
            || !/^(?:\d+(?:\.\d*)?|\.\d+)$/.test(token)
        ) {
            throw new Error("Expected number")
        }

        return Number(token)
    }

    function power() {

        const left = primary()

        if (tokens[index] === "^") {

            index++

            return Math.pow(left, unary())
        }

        return left
    }

    function unary() {

        if (tokens[index] === "+") {
            index++
            return unary()
        }

        if (tokens[index] === "-") {
            index++
            return -unary()
        }

        return power()
    }

    function term() {

        let value = unary()

        while (
            tokens[index] === "*"
            || tokens[index] === "/"
            || tokens[index] === "%"
        ) {

            const operator = tokens[index++]

            const right = unary()

            if (
                (operator === "/" || operator === "%")
                && right === 0
            ) {
                throw new Error("Division by zero")
            }

            if (operator === "*")
                value *= right

            else if (operator === "/")
                value /= right

            else
                value %= right
        }

        return value
    }

    function expression() {

        let value = term()

        while (
            tokens[index] === "+"
            || tokens[index] === "-"
        ) {

            const operator = tokens[index++]

            const right = term()

            value = operator === "+" ? value + right : value - right
        }

        return value
    }

    try {

        const result = expression()

        if (index !== tokens.length)
            throw new Error("Unexpected expression token")

        if (!Number.isFinite(result))
            throw new Error("Invalid result")

        return {
            valid: true,
            value: Number(result.toPrecision(12)),
            error: ""
        }

    } catch (error) {

        return {
            valid: false,
            value: null,
            error: String(error.message || error)
        }
    }
}