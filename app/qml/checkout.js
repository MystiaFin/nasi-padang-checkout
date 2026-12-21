// money and item helpers shared by the screens
// an item is { name, price (Rp per unit), unit, count }
.pragma library

function rupiah(value) {
    return "Rp " + Number(value).toLocaleString(Qt.locale("id_ID"), "f", 0)
}

function total(items) {
    let sum = 0

    for (const item of items)
        sum += item.price * item.count

    return sum
}

// items the customer keeps (count above 0)
function chosenItems(items) {
    return items.filter(item => item.count > 0)
}

// a new list, so QML sees the change; count never goes below 0
function withCountChanged(items, index, delta) {
    const changed = items.slice()
    const count = Math.max(0, changed[index].count + delta)

    changed[index] = Object.assign({}, changed[index], { count: count })

    return changed
}
