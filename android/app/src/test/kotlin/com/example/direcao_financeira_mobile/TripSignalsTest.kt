package com.example.direcao_financeira_mobile
import org.junit.Assert.*
import org.junit.Test

class TripSignalsTest {
    @Test fun distinguishesActionsFromCompletedSteps() {
        assertNull(TripSignals.action("Encontro com Maria · Iniciar viagem", "ACCEPTED"))
        assertEquals("start", TripSignals.action("Encerrar viagem", "ACCEPTED"))
        assertNull(TripSignals.action("Finalizar viagem", "IN_PROGRESS"))
        assertEquals("end", TripSignals.action("Viagem concluída", "IN_PROGRESS"))
        assertNull(TripSignals.action("Viagem concluída", "ACCEPTED"))
        assertNull(TripSignals.action("Viagem cancelada · pagamento recebido", "IN_PROGRESS"))
        assertNull(TripSignals.action("R$ 20,20 · Aceitar", "IN_PROGRESS"))
    }
}
