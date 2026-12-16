`timescale 1ns / 1ps

module calculator_keypad #(
     parameter int RowCycles = 25000,
     parameter int BlankCycles = 20,
      parameter int SettleCycles = 20,
      parameter int DebounceFrames = 5
)(
      input logic clk,
      input logic reset_n,
      input logic [3:0] columns,
      output logic [3:0] rows,
      output logic [3:0] key_code,
      output logic [1:0] key_type,
      output logic key_valid
);
      // One row interval: 250 us at 100 MHz.
      localparam int SampleCycles =
          RowCycles - BlankCycles - SettleCycles;
      // Require a stable release before scanning resumes.
      localparam int ReleaseCycles =
          4 * RowCycles * DebounceFrames;
      localparam int TimerWidth = $clog2(RowCycles + 1);
      localparam int FrameWidth = $clog2(DebounceFrames + 1);
      localparam int ReleaseWidth = $clog2(ReleaseCycles + 1);
      typedef enum logic [2:0] {
          ROW_BLANK,
          ROW_SETTLE,
          ROW_SAMPLE,
          FRAME_CHECK,
          KEY_HELD
      } state_t;
      state_t state, next_state;
      logic [TimerWidth-1:0] timer;
      logic [1:0] scan_row, held_row;
      logic [3:0] col_meta, col_sync;
      logic [1:0] column_index;
      logic column_one_hot;
      logic [1:0] frame_hits;
      logic [3:0] frame_code;
      logic [1:0] frame_row;
      logic [3:0] last_code;
     logic [1:0] last_row;
     logic [FrameWidth-1:0] stable_frames;
     logic [ReleaseWidth-1:0] release_timer;
     // Physical keypad layout:
     // 1 2 3 A
     // 4 5 6 B
     // 7 8 9 C
     // * 0 # D
     //
     // A-D are mapped to C-F for arithmetic.
     // * and # both represent equals (code A).
     function automatic logic [3:0] decode_key(
         input logic [1:0] row,
         input logic [1:0] col
     );
         case ({row, col})
             4'b0000: decode_key = 4'd1;
             4'b0001: decode_key = 4'd2;
             4'b0010: decode_key = 4'd3;
             4'b0011: decode_key = 4'hC;
              4'b0100: decode_key = 4'd4;
              4'b0101: decode_key = 4'd5;
              4'b0110: decode_key = 4'd6;
              4'b0111: decode_key = 4'hD;
              4'b1000: decode_key = 4'd7;
              4'b1001: decode_key = 4'd8;
              4'b1010: decode_key = 4'd9;
              4'b1011: decode_key = 4'hE;
              4'b1100: decode_key = 4'hA;
              4'b1101: decode_key = 4'd0;
              4'b1110: decode_key = 4'hA;
              4'b1111: decode_key = 4'hF;
             default: decode_key = 4'hB;
         endcase
     endfunction
     // Decode key category.
     function automatic logic [1:0] decode_type(
         input logic [3:0] code
     );
         if (code <= 4'd9)
             decode_type = 2'b00; // Number
         else if (code == 4'hA)
             decode_type = 2'b10; // Equals
         else
             decode_type = 2'b01; // Operation
     endfunction
     // Synchronize the asynchronous column inputs.
     always_ff @(posedge clk) begin
          if (!reset_n) begin
               col_meta <= 4'b0000;
               col_sync <= 4'b0000;
          end
          else begin
               col_meta <= columns;
               col_sync <= col_meta;
          end
     end
     // Only accept exactly one asserted column.
     always_comb begin
         column_one_hot = 1'b1;
         column_index = 2'd0;
            case (col_sync)
                4'b0001: column_index = 2'd0;
                4'b0010: column_index = 2'd1;
                4'b0100: column_index = 2'd2;
                4'b1000: column_index = 2'd3;
                default: column_one_hot = 1'b0;
            endcase
     end
     // Drive one row high, with blanking between rows.
     always_comb begin
         rows = 4'b0000;
            case (state)
                ROW_SETTLE, ROW_SAMPLE:
                    rows = 4'b0001 << scan_row;
                KEY_HELD:
                    rows = 4'b0001 << held_row;
                default: ;
            endcase
     end
     // Combinational FSM transitions.
     always_comb begin
         next_state = state;
            case (state)
                ROW_BLANK:
                    if (timer == BlankCycles - 1)
                        next_state = ROW_SETTLE;
                ROW_SETTLE:
                    if (timer == SettleCycles - 1)
                        next_state = ROW_SAMPLE;
                ROW_SAMPLE:
                    if (timer == SampleCycles - 1) begin
                         if (scan_row == 2'd3)
                             next_state = FRAME_CHECK;
                         else
                             next_state = ROW_BLANK;
                    end
                FRAME_CHECK: begin
                    next_state = ROW_BLANK;
                       if (frame_hits == 2'd1 &&
                           frame_code == last_code &&
                           frame_row == last_row &&
                           stable_frames == DebounceFrames - 1)
                           next_state = KEY_HELD;
                end
                KEY_HELD:
                    if (col_sync == 4'b0000 &&
                        release_timer == ReleaseCycles - 1)
                        next_state = ROW_BLANK;
                default: next_state = ROW_BLANK;
            endcase
     end
     // Clocked state and data registers.
     always_ff @(posedge clk) begin
         if (!reset_n) begin
              state         <= ROW_BLANK;
              timer         <= '0;
              scan_row      <= 2'd0;
              held_row      <= 2'd0;
              frame_hits    <= 2'd0;
              frame_code    <= 4'd0;
              frame_row     <= 2'd0;
              last_code     <= 4'hB;
              last_row      <= 2'd3;
              stable_frames <= '0;
              release_timer <= '0;
              key_code      <= 4'd0;
              key_type      <= 2'b00;
              key_valid     <= 1'b0;
         end
         else begin
              state <= next_state;
              key_valid <= 1'b0; // Pulse for one clock only.
              if (state != next_state)
                  timer <= '0;
              else if (state != KEY_HELD)
                  timer <= timer + 1'b1;
              case (state)
                   ROW_SAMPLE: begin
                       if (next_state != ROW_SAMPLE) begin
                           // Count detections across the scan.
                           // Two detections make the frame invalid.
                           if (col_sync != 4'b0000) begin
                                if (column_one_hot &&
                                     frame_hits == 2'd0) begin
                                     frame_hits <= 2'd1;
                                     frame_code <= decode_key(
                                         scan_row, column_index
                                     );
                                     frame_row <= scan_row;
                                end
                                else
                                     frame_hits <= 2'd2;
                           end
                                 scan_row <= scan_row + 2'd1;
                          end
                   end
                   FRAME_CHECK: begin
                       frame_hits <= 2'd0;
                          if (frame_hits == 2'd1) begin
                              if (frame_code == last_code &&
                                  frame_row == last_row) begin
                                     if (stable_frames ==
                                          DebounceFrames - 1) begin
                                          key_code <= frame_code;
                                          key_type <= decode_type(frame_code);
                                          key_valid <= 1'b1;
                                          held_row <= frame_row;
                                          stable_frames <= '0;
                                          release_timer <= '0;
                                     end
                                     else
                                          stable_frames <=
                                              stable_frames + 1'b1;
                                 end
                                 else begin
                                      last_code <= frame_code;
                                      last_row <= frame_row;
                                      stable_frames <= 1;
                                 end
                          end
                          else
                               stable_frames <= '0;
                   end
                   KEY_HELD: begin
                       // Wait for continuous released input.
                       if (col_sync == 4'b0000) begin
                           if (next_state == ROW_BLANK) begin
                                release_timer <= '0;
                                stable_frames <= '0;
                                last_code <= 4'hB;
                                last_row <= 2'd3;
                                scan_row <= 2'd0;
                           end
                           else
                                        release_timer <= release_timer + 1'b1;
                               end
                               else
                                    release_timer <= '0;
                        end
                        default: ;
                    endcase
             end
      end
 endmodule
