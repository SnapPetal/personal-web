package biz.thonbecker.personal.booking.platform.web.model;

import biz.thonbecker.personal.booking.domain.Booking;
import biz.thonbecker.personal.booking.domain.BookingType;
import biz.thonbecker.personal.booking.domain.TimeSlot;
import java.util.List;

/** Read model used by the external booking administration client. */
public record BookingAdminSnapshot(
        List<BookingType> bookingTypes, List<Booking> bookings, List<TimeSlot> availabilitySlots) {}
